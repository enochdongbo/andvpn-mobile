pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.3.1" apply false
    id("org.jetbrains.kotlin.android") version "2.4.20" apply false
}

include(":app")
include(":ics-openvpn")
include(":amneziawg")
project(":amneziawg").projectDir = File(rootDir, "amneziawg-android/tunnel")
project(":amneziawg").buildFileName = "../../scripts/amneziawg-module.gradle.kts"
project(":ics-openvpn").projectDir = File(rootDir, "ics-openvpn/main")
project(":ics-openvpn").buildFileName = "../../scripts/ics-openvpn-module.gradle.kts"
