package kittoku.mvc.control

import kittoku.mvc.ControlMessage
import kittoku.mvc.Result
import kittoku.mvc.SharedBridge
import kittoku.mvc.Where
import kittoku.mvc.client.ARPClient
import kittoku.mvc.client.ARP_NEGOTIATION_TIMEOUT
import kittoku.mvc.client.DHCP_NEGOTIATION_TIMEOUT
import kittoku.mvc.client.DhcpClient
import kittoku.mvc.client.SOFTETHER_NEGOTIATION_TIMEOUT
import kittoku.mvc.client.SoftEtherClient
import kittoku.mvc.debug.SoftEtherException
import kittoku.mvc.debug.assertAlways
import kittoku.mvc.io.incoming.IncomingManager
import kittoku.mvc.io.outgoing.OutgoingManager
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withTimeoutOrNull
import java.io.IOException
import javax.net.ssl.SSLException


internal class Controller(private val bridge: SharedBridge) {
    private var jobMain: Job? = null

    private var incomingManager: IncomingManager? = null
    private var outgoingManager: OutgoingManager? = null

    private var softEtherClient: SoftEtherClient? = null
    private var dhcpClient: DhcpClient? = null
    private var arpClient: ARPClient? = null

    private var isClosing = false
    private val mutex = Mutex()

    internal fun run() {
        launchJobMain()
    }

    private fun launchJobMain() {
        jobMain = bridge.scope.launch(bridge.handler) {


            bridge.attachTCPTerminal()

            bridge.udpAccelerationConfig?.also {
                it.initializeNATTAddress()
                bridge.attachUDPTerminal()
            }

            bridge.attachIPTerminal()


            IncomingManager(bridge).also {
                it.launchJobTCP()
                incomingManager = it
            }


            // SoftEther negotiation
            SoftEtherClient(bridge).also {
                softEtherClient = it
                incomingManager!!.registerMailbox(it)
                it.launchJobNegotiation()

                if (!expectProceeded(Where.SOFTETHER, SOFTETHER_NEGOTIATION_TIMEOUT)) {
                    return@launch
                }

                incomingManager!!.unregisterMailbox(it)
            }


            // DHCP negotiation
            DhcpClient(bridge).also {
                dhcpClient = it
                incomingManager!!.registerMailbox(it)
                it.launchJobNegotiation()

                if (!expectProceeded(Where.DHCP, DHCP_NEGOTIATION_TIMEOUT)) {
                    return@launch
                }

                incomingManager!!.unregisterMailbox(dhcpClient)
            }


            // ARP negotiation
            ARPClient(bridge).also {
                arpClient = it
                incomingManager!!.registerMailbox(it)
                it.launchJobNegotiation()

                if (!expectProceeded(Where.ARP, ARP_NEGOTIATION_TIMEOUT)) {
                    return@launch
                }

                it.launchJobControl()
            }


            // Establish VPN connection
            bridge.tcpTerminal!!.setTimeoutForData()
            bridge.ipTerminal!!.initializeBuilder()

            OutgoingManager(bridge).also {
                outgoingManager = it
                it.launchJobRetrieve()
                it.launchJobMain()
            }

            bridge.udpAccelerationConfig?.also {
                incomingManager!!.launchJobUDP()
            }



            bridge.onConnected()

            expectProceeded(Where.CONTROL, null) // wait until disconnection
        }
    }

    private suspend fun expectProceeded(where: Where, timeout: Long?): Boolean {
        val received = if (timeout != null) {
            withTimeoutOrNull(timeout) {
                bridge.controlMailbox.receive()
            } ?: ControlMessage(where, Result.ERR_TIMEOUT)
        } else {
            bridge.controlMailbox.receive()
        }

        if (received.result == Result.PROCEEDED) {
            assertAlways(received.from == where)

            return true
        }

        kill(SoftEtherException("Timed out waiting for the SoftEther server (${received.from.name})."))

        return false
    }

    internal fun kill(throwable: Throwable?) {
        bridge.scope.launch {
            mutex.withLock {
                if (!isClosing) {
                    isClosing = true
                    bridge.failureCause = throwable

                    cancelClients()
                    closeTerminals()
                    jobMain?.cancel()

                    bridge.onClosed(
                        when (throwable) {
                            null -> null
                            is SoftEtherException -> throwable.message
                            is SSLException -> "The SoftEther server's certificate was not accepted."
                            is IOException -> "The SoftEther server could not be reached."
                            else -> "The SoftEther server gave an unexpected answer."
                        },
                    )
                }
            }
        }
    }

    private fun cancelClients() {
        softEtherClient?.cancel()
        dhcpClient?.cancel()
        arpClient?.cancel()
        incomingManager?.cancel()
        outgoingManager?.cancel()
    }

    private fun closeTerminals() {
        bridge.tcpTerminal?.close()
        bridge.udpTerminal?.close()
        bridge.ipTerminal?.close()
    }
}