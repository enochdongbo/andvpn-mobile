package kittoku.mvc

import android.net.VpnService
import kittoku.mvc.extension.nextBytes
import kittoku.mvc.extension.toHexString
import kittoku.mvc.teminal.IPTerminal
import kittoku.mvc.teminal.TCPTerminal
import kittoku.mvc.teminal.UDPStatus
import kittoku.mvc.teminal.UDPTerminal
import kittoku.mvc.unit.ETHERNET_HEADER_SIZE
import kittoku.mvc.unit.ETHERNET_MAC_ADDRESS_SIZE
import kittoku.mvc.unit.ETHERNET_MAX_MTU
import kittoku.mvc.unit.IPv4_ADDRESS_SIZE
import kotlinx.coroutines.CoroutineExceptionHandler
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.channels.Channel
import java.net.Inet4Address
import java.security.SecureRandom
import java.util.concurrent.atomic.AtomicLong
import javax.crypto.SecretKey
import javax.net.ssl.SSLSocket
import javax.net.ssl.SSLSocketFactory


internal enum class Where {
    SOFTETHER,
    DHCP,
    ARP,
    CONTROL,
}

internal enum class Result {
    PROCEEDED,

    // common errors
    ERR_TIMEOUT,
    INVALID_CONFIGURATION,
}

internal data class ControlMessage(
    val from: Where,
    val result: Result,
    val supplement: String? = null
)

internal class UDPAccelerationConfig(random: SecureRandom) {
    internal var status = UDPStatus.CLOSED

    internal lateinit var clientReportedAddress: Inet4Address
    internal var clientNATTAddress: Inet4Address? = null
    internal var clientReportedPort = 0
    internal var clientNATTPort = 0
    internal var clientCookie = 0
    internal lateinit var clientKey: SecretKey

    internal var serverCurrentAddress: Inet4Address? = null
    internal lateinit var serverReportedAddress: Inet4Address
    internal var serverNATTAddress: Inet4Address? = null
    internal var serverCurrentPort = 0
    internal var serverReportedPort = 0
    internal var serverNATTPort = 0
    internal var serverCookie = 0
    internal lateinit var serverKey: SecretKey

    private val nattHostname: String
    internal lateinit var nattAddress: Inet4Address

    internal val validServerPorts: List<Int>
        get() = mutableListOf<Int>().also {
            if (serverCurrentPort != 0) {
                it.add(serverCurrentPort)
            }

            if (serverReportedPort != 0 && serverReportedPort != serverCurrentPort) {
                it.add(serverReportedPort)
            }

            if (serverNATTPort != 0 && serverNATTPort != serverCurrentPort && serverNATTPort != serverReportedPort) {
                it.add(serverNATTPort)
            }
        }

    internal val validServerAddresses: List<Inet4Address>
        get() = mutableListOf<Inet4Address>().also { list ->
            serverCurrentAddress?.also {
                list.add(it)
            }

            serverReportedAddress.also {
                if (it != serverCurrentAddress) {
                    list.add(it)
                }
            }

            serverNATTAddress?.also {
                if (it != serverCurrentAddress && it != serverReportedAddress) {
                    list.add(it)
                }
            }
        }

    init {
        val hex = random.nextBytes(1).toHexString().lowercase()
        nattHostname = "x${hex[0]}.x${hex[1]}.dev.servers.nat-traversal.softether-network.net"
    }

    internal fun initializeNATTAddress() {
        nattAddress = Inet4Address.getByName(nattHostname) as Inet4Address
    }
}

internal class SharedBridge(internal val scope: CoroutineScope, internal val handler: CoroutineExceptionHandler) {
    internal lateinit var service: VpnService
    internal var onConnected: () -> Unit = {}
    /** The phone's own trusted authorities; a test passes its throwaway one. */
    internal var socketFactory = SSLSocketFactory.getDefault() as SSLSocketFactory
    /** What ended the connection, for tests. */
    internal var failureCause: Throwable? = null
    internal var onClosed: (String?) -> Unit = {}
    internal val receivedBytes = AtomicLong()
    internal val sentBytes = AtomicLong()
    internal lateinit var socket: SSLSocket

    internal var tcpTerminal: TCPTerminal? = null
    internal var udpTerminal: UDPTerminal? = null
    internal var ipTerminal: IPTerminal? = null

    internal val controlMailbox = Channel<ControlMessage>(1)
    internal val httpRequestChannel = Channel<Boolean>(1)

    internal var serverPort: Int = 0
    internal var serverHostname: String = ""
    internal var serverHubName: String = ""
    internal var clientUsername: String = ""
    internal var clientPassword: String = ""
    internal val clientMacAddress = ByteArray(ETHERNET_MAC_ADDRESS_SIZE)

    internal var sslVersion = "DEFAULT"
    internal var doSelectCipherSuites = false
    internal val selectedCipherSuites = mutableListOf<String>()

    internal var udpAccelerationConfig: UDPAccelerationConfig? = null

    internal var internalEthernetMTU = 0
    internal var maxInternalFrameSize = 0

    internal val assignedIpAddress = ByteArray(IPv4_ADDRESS_SIZE)
    internal val subnetMask = ByteArray(IPv4_ADDRESS_SIZE)
    internal val defaultGatewayIpAddress = ByteArray(IPv4_ADDRESS_SIZE)
    internal val defaultGatewayMacAddress = ByteArray(ETHERNET_MAC_ADDRESS_SIZE)
    internal val dhcpServerIpAddress  = ByteArray(IPv4_ADDRESS_SIZE)

    internal var dnsServerIpAddress: ByteArray? = null
    internal var leaseTime: Long? = null


    internal val random = SecureRandom()

    /** Uses the AndVPN profile. UDP acceleration stays off. */
    internal fun prepareParameters(
        hostname: String,
        port: Int,
        hub: String,
        username: String,
        password: String,
    ) {
        serverHostname = hostname
        serverPort = port
        serverHubName = hub
        clientUsername = username
        clientPassword = password
        random.nextBytes(clientMacAddress)
        clientMacAddress[0] = 0x5E // a locally administered address

        internalEthernetMTU = ETHERNET_MAX_MTU
        maxInternalFrameSize = internalEthernetMTU + ETHERNET_HEADER_SIZE
    }

    internal fun attachTCPTerminal() {
        tcpTerminal = TCPTerminal(this)
    }

    internal fun attachUDPTerminal() {
        udpTerminal = UDPTerminal(this)
    }

    internal fun attachIPTerminal() {
        ipTerminal = IPTerminal(this)
    }
}