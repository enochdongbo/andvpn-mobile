package com.andgroupco.andvpn_mobile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import kotlin.io.path.createTempDirectory

class EnginePathsTest {
    @Test
    fun specForMapsProtocols() {
        assertEquals("xray", EnginePaths.specFor("V2RAY")?.folder)
        assertEquals("libxray.so", EnginePaths.specFor("v2ray")?.binary)
        assertEquals("openvpn", EnginePaths.specFor("OPENVPN")?.folder)
        assertEquals("libopenvpn.so", EnginePaths.specFor("OPENVPN")?.binary)
        assertNull(EnginePaths.specFor("WIREGUARD"))
        assertNull(EnginePaths.specFor("OPENCONNECT"))
    }

    @Test
    fun resolvePrefersSidecarOverNativeLib() {
        val root = createTempDirectory("andvpn-engine-paths").toFile()
        try {
            val filesDir = File(root, "files").apply { mkdirs() }
            val native = File(root, "lib").apply { mkdirs() }
            val sidecar = File(filesDir, "engines/xray/libxray.so")
            sidecar.parentFile.mkdirs()
            sidecar.writeText("sidecar")
            File(native, "libxray.so").writeText("jni")

            val resolved = EnginePaths.resolve(filesDir, native, "V2RAY")
            assertEquals(sidecar.absolutePath, resolved!!.absolutePath)
        } finally {
            root.deleteRecursively()
        }
    }

    @Test
    fun resolveFallsBackToNativeLibraryDir() {
        val root = createTempDirectory("andvpn-engine-native").toFile()
        try {
            val filesDir = File(root, "files").apply { mkdirs() }
            val native = File(root, "lib").apply { mkdirs() }
            val bundled = File(native, "libopenvpn.so").apply { writeText("jni") }

            val resolved = EnginePaths.resolve(filesDir, native, "OPENVPN")
            assertEquals(bundled.absolutePath, resolved!!.absolutePath)
        } finally {
            root.deleteRecursively()
        }
    }

    @Test
    fun resolveMissingReturnsNull() {
        val root = createTempDirectory("andvpn-engine-miss").toFile()
        try {
            val filesDir = File(root, "files").apply { mkdirs() }
            assertNull(EnginePaths.resolve(filesDir, null, "V2RAY"))
            assertNull(EnginePaths.resolve(filesDir, null, "WIREGUARD"))
        } finally {
            root.deleteRecursively()
        }
    }

    @Test
    fun readyMarkerIsStable() {
        assertTrue(EnginePaths.READY_MARKER.contains("READY"))
    }
}
