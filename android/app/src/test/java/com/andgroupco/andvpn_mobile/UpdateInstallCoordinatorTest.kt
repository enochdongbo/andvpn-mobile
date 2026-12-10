package com.andgroupco.andvpn_mobile

import java.io.File
import kotlin.io.path.createTempDirectory
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class UpdateInstallCoordinatorTest {
    @Test
    fun missingInstallPermissionRequestsSettingsWithoutLaunchingInstaller() {
        val apk = createApk()
        try {
            val gateway = FakeUpdateInstallGateway(canInstall = false)

            val result = UpdateInstallCoordinator(gateway).installApk(apk.absolutePath)

            assertEquals(ApkInstallHandoff.PERMISSION_REQUIRED, result)
            assertTrue(gateway.permissionSettingsOpened)
            assertFalse(gateway.installedApks.isNotEmpty())
        } finally {
            apk.parentFile?.deleteRecursively()
        }
    }

    @Test
    fun grantedInstallPermissionLaunchesInstallerForDownloadedApk() {
        val apk = createApk()
        try {
            val gateway = FakeUpdateInstallGateway(canInstall = true)

            val result = UpdateInstallCoordinator(gateway).installApk(apk.absolutePath)

            assertEquals(ApkInstallHandoff.INSTALLER_OPENED, result)
            assertFalse(gateway.permissionSettingsOpened)
            assertEquals(listOf(apk), gateway.installedApks)
        } finally {
            apk.parentFile?.deleteRecursively()
        }
    }

    @Test(expected = IllegalArgumentException::class)
    fun rejectsMissingApkFiles() {
        UpdateInstallCoordinator(FakeUpdateInstallGateway(canInstall = true))
            .installApk("missing.apk")
    }

    private fun createApk(): File {
        val directory = createTempDirectory("andvpn-apk-install").toFile()
        return File(directory, "update.apk").apply { writeBytes(byteArrayOf(1, 2, 3)) }
    }

    private class FakeUpdateInstallGateway(
        private val canInstall: Boolean,
    ) : UpdateInstallGateway {
        var permissionSettingsOpened = false
        val installedApks = mutableListOf<File>()

        override fun canRequestPackageInstalls(): Boolean = canInstall

        override fun openInstallPermissionSettings() {
            permissionSettingsOpened = true
        }

        override fun launchInstaller(apk: File) {
            installedApks.add(apk)
        }
    }
}
