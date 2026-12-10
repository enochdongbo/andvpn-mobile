package com.andgroupco.andvpn_mobile

import java.io.File

internal enum class ApkInstallHandoff {
    PERMISSION_REQUIRED,
    INSTALLER_OPENED,
}

internal interface UpdateInstallGateway {
    fun canRequestPackageInstalls(): Boolean

    fun openInstallPermissionSettings()

    fun launchInstaller(apk: File)
}

internal class UpdateInstallCoordinator(
    private val gateway: UpdateInstallGateway,
) {
    fun installApk(path: String): ApkInstallHandoff {
        val apk = File(path)
        require(apk.isFile && apk.extension.equals("apk", ignoreCase = true)) {
            "The downloaded update APK is missing or invalid."
        }

        if (!gateway.canRequestPackageInstalls()) {
            gateway.openInstallPermissionSettings()
            return ApkInstallHandoff.PERMISSION_REQUIRED
        }

        gateway.launchInstaller(apk)
        return ApkInstallHandoff.INSTALLER_OPENED
    }
}
