plugins {
    id("com.android.library")
}

// Upstream v0.7.64 detects its OpenVPN 2-only build from this path.
layout.buildDirectory.set(
    rootProject.layout.buildDirectory.dir("intermediates/cmake/ics-openvpn-skeleton"),
)

android {
    namespace = "de.blinkt.openvpn"
    compileSdk = 37
    ndkVersion = "28.2.13676358"

    buildFeatures {
        aidl = true
        buildConfig = true
    }

    defaultConfig {
        minSdk = 21
        buildConfigField("boolean", "openvpn3", "false")
        // Test builds compile OpenVPN for one phone type only, as libv2ray does.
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
                arguments += listOf("-DOPENVPN3OSSL=ON", "-DOPENVPN2MBED=OFF")
                arguments += "-DCMAKE_PROJECT_INCLUDE=${File("${rootDir}/scripts/ics-openvpn-cmake-compat.cmake").absolutePath}"
            }
        }
    }

    flavorDimensions += "implementation"
    productFlavors {
        create("skeleton") {
            dimension = "implementation"
        }
    }

    externalNativeBuild {
        cmake {
            path = File("${projectDir}/src/main/cpp/CMakeLists.txt")
            version = "3.22.1"
        }
    }

    sourceSets {
        getByName("main") {
            manifest.srcFile("${rootDir}/scripts/ics-openvpn-AndroidManifest.xml")
            java.srcDirs("src/main/java")
            aidl.srcDirs("src/main/aidl")
            res.srcDirs("src/main/res")
            assets.srcDirs("src/main/assets", "build/ovpnassets")
        }
        getByName("skeleton") {
            java.srcDirs("src/skeleton/java")
            res.srcDirs("src/skeleton/res")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }

    testOptions {
        unitTests.isIncludeAndroidResources = true
    }
}

dependencies {
    implementation("androidx.annotation:annotation:1.9.1")
    implementation("androidx.core:core:1.13.1")
    implementation("androidx.appcompat:appcompat:1.7.0")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.8.3")
    implementation("androidx.lifecycle:lifecycle-viewmodel-ktx:2.8.3")
    implementation("androidx.preference:preference-ktx:1.2.1")
    implementation("com.google.android.material:material:1.12.0")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.14.1")
}
