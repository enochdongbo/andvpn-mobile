package com.andgroupco.andvpn_mobile

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.os.IBinder
import android.os.ParcelFileDescriptor
import android.os.RemoteException
import android.util.Log
import de.blinkt.openvpn.core.ConnectionStatus
import de.blinkt.openvpn.core.IServiceStatus
import de.blinkt.openvpn.core.IStatusCallbacks
import de.blinkt.openvpn.core.LogItem
import de.blinkt.openvpn.core.OpenVPNService
import de.blinkt.openvpn.core.OpenVPNStatusService
import java.io.DataInputStream
import java.io.IOException

object OpenVpnStatusBridge {
    private const val TAG = "OpenVpnStatusBridge"
    private val lock = Object()

    @Volatile
    private var service: IServiceStatus? = null
    private var bindRequested = false
    private var bindFailed = false

    private val callback = object : IStatusCallbacks.Stub() {
        override fun newLogItem(item: LogItem?) = Unit

        override fun updateStateString(
            state: String?,
            msg: String?,
            resid: Int,
            level: ConnectionStatus?,
            intent: Intent?,
        ) {
            OpenVpnProtocolEngine.onState(state.orEmpty(), level ?: ConnectionStatus.UNKNOWN_LEVEL)
        }

        override fun updateByteCount(inBytes: Long, outBytes: Long) {
            OpenVpnProtocolEngine.onByteCount(inBytes, outBytes)
        }

        override fun connectedVPN(uuid: String?) = Unit

        override fun notifyProfileVersionChanged(uuid: String?, profileVersion: Int) = Unit
    }

    private val connection = object : ServiceConnection {
        override fun onServiceConnected(name: ComponentName?, binder: IBinder?) {
            val remote = IServiceStatus.Stub.asInterface(binder) ?: run {
                synchronized(lock) {
                    bindFailed = true
                    lock.notifyAll()
                }
                return
            }

            try {
                drainStatusLogPipe(remote.registerStatusCallback(callback))
            } catch (error: RemoteException) {
                Log.w(TAG, "Could not register OpenVPN status callback", error)
                synchronized(lock) {
                    bindFailed = true
                    lock.notifyAll()
                }
                return
            }

            synchronized(lock) {
                service = remote
                bindFailed = false
                lock.notifyAll()
            }
        }

        override fun onServiceDisconnected(name: ComponentName?) {
            synchronized(lock) {
                service = null
                lock.notifyAll()
            }
            OpenVpnProtocolEngine.onBridgeDisconnected()
        }
    }

    fun ensureBound(context: Context) {
        synchronized(lock) {
            if (bindRequested) return
            bindRequested = true
        }

        val intent = Intent(context, OpenVPNStatusService::class.java).apply {
            action = OpenVPNService.START_SERVICE
        }
        val bound = try {
            context.applicationContext.bindService(intent, connection, Context.BIND_AUTO_CREATE)
        } catch (error: SecurityException) {
            Log.e(TAG, "OpenVPN status service binding was denied", error)
            false
        }

        if (!bound) {
            synchronized(lock) {
                bindFailed = true
                lock.notifyAll()
            }
        }
    }

    fun awaitService(timeoutMs: Long): Boolean {
        val deadline = System.currentTimeMillis() + timeoutMs
        synchronized(lock) {
            while (service == null && !bindFailed) {
                val remaining = deadline - System.currentTimeMillis()
                if (remaining <= 0) break
                lock.wait(remaining)
            }
            return service != null
        }
    }

    fun currentByteCounts(): Pair<Long, Long>? {
        val remote = service ?: return null
        return try {
            val history = remote.trafficHistory
            val latest = history.seconds.lastOrNull()
            Pair(latest?.`in` ?: 0L, latest?.out ?: 0L)
        } catch (error: RemoteException) {
            Log.w(TAG, "Could not read OpenVPN traffic history", error)
            null
        }
    }

    private fun drainStatusLogPipe(descriptor: ParcelFileDescriptor) {
        Thread({
            try {
                DataInputStream(ParcelFileDescriptor.AutoCloseInputStream(descriptor)).use { input ->
                    while (true) {
                        val length = input.readUnsignedShort()
                        if (length == 0x7fff) break
                        val record = ByteArray(length)
                        input.readFully(record)
                    }
                }
            } catch (error: IOException) {
                Log.w(TAG, "OpenVPN status log stream ended", error)
            }
        }, "AndVPN-OpenVPNLogDrain").apply {
            isDaemon = true
            start()
        }
    }
}
