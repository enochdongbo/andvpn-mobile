// Builds the tunnel library of the pinned amneziawg-android source. It speaks
// plain WireGuard and, with extra settings in the profile, disguised WireGuard.
plugins {
    id("com.android.library")
}

layout.buildDirectory.set(rootProject.layout.buildDirectory.dir("amneziawg"))

android {
    namespace = "org.amnezia.awg.tunnel"
    compileSdk = 37
    ndkVersion = "28.2.13676358"

    defaultConfig {
        minSdk = 24
        val abi = mapOf(
            "arm" to "armeabi-v7a",
            "arm64" to "arm64-v8a",
            "386" to "x86",
            "amd64" to "x86_64",
        )[System.getenv("ANDVPN_ANDROID_ARCH")]
        if (abi != null) {
            ndk { abiFilters += abi }
        }
        externalNativeBuild {
            cmake {
                // Only the Go engine: the command-line tools need a rooted phone.
                targets("libwg-go.so")
                arguments(
                    "-DGRADLE_USER_HOME=${gradle.gradleUserHomeDir}",
                    "-DANDROID_PACKAGE_NAME=com.andgroupco.andvpn_mobile",
                )
            }
        }
    }

    externalNativeBuild {
        cmake {
            path = File("${projectDir}/tools/CMakeLists.txt")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    lint {
        disable += setOf("LongLogTag", "NewApi")
    }
}

dependencies {
    implementation("androidx.annotation:annotation:1.9.1")
    implementation("androidx.collection:collection:1.4.0")
    compileOnly("com.google.code.findbugs:jsr305:3.0.2")
}
