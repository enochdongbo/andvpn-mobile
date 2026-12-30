import java.io.File

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.andgroupco.andvpn_mobile"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.andgroupco.andvpn_mobile"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
        missingDimensionStrategy("implementation", "skeleton")
    }

    bundle {
        abi { enableSplit = true }
        density { enableSplit = true }
        language { enableSplit = true }
    }

    sourceSets {
        getByName("main") { jniLibs.srcDir("libs/openconnect") }
    }

    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }

    // Fails the build when code needs a newer Android than the oldest we support.
    lint {
        checkOnly += "NewApi"
        abortOnError = true
        textReport = true
    }

    testOptions {
        unitTests.isIncludeAndroidResources = true
        // Say why a test failed, not only where.
        unitTests.all {
            it.testLogging { exceptionFormat = org.gradle.api.tasks.testing.logging.TestExceptionFormat.FULL }
        }
    }

    // Releases are signed with the key the workflow takes from GitHub secrets
    // (scripts/set-android-signing-secrets.sh), so any computer can release.
    val releaseKey = System.getenv("ANDVPN_KEYSTORE_PATH")
    signingConfigs {
        if (!releaseKey.isNullOrEmpty()) {
            create("release") {
                storeFile = file(releaseKey)
                storePassword = System.getenv("ANDVPN_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ANDVPN_KEY_ALIAS")
                keyPassword = System.getenv("ANDVPN_KEY_PASSWORD")
            }
        }
    }

    // The Google Play build (ANDVPN_PLAY=true) leaves updating to Play.
    if (System.getenv("ANDVPN_PLAY") == "true") {
        sourceSets.getByName("release").manifest.srcFile("src/play/AndroidManifest.xml")
    }

    buildTypes {
        debug {
            // A test build installs beside the released app and keeps its profiles.
            applicationIdSuffix = ".test"
        }
        release {
            // Without a key (a local try-out) the debug key is used; phones with
            // the released app will not accept that build as an update.
            signingConfig = signingConfigs.findByName("release")
                ?: signingConfigs.getByName("debug")
            // The connection engines are called from native code by name.
            // Shrinking would rename them and break only the released app, so
            // release keeps the same Java code as the tested debug build.
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation(project(":ics-openvpn"))
    implementation(project(":amneziawg"))
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2")
    constraints {
        implementation("androidx.camera:camera-camera2:1.5.0") {
            because("Use the maintained Android camera stack without raising the iOS minimum.")
        }
        implementation("androidx.camera:camera-lifecycle:1.5.0") {
            because("Use the maintained Android camera stack without raising the iOS minimum.")
        }
        implementation("com.google.mlkit:barcode-scanning:17.3.0") {
            because("Keep Android QR scanning on the current scanner dependency version.")
        }
    }
    implementation(fileTree("libs") { include("*.aar", "*.jar") })

    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.14.1")
    androidTestImplementation("androidx.test:runner:1.6.2")
    androidTestImplementation("androidx.test.ext:junit:1.2.1")
}

val buildLibv2ray by tasks.registering(Exec::class) {
    val script = rootProject.file("../scripts/build-libv2ray.sh")
    val patches = rootProject.file("../scripts/patches")
    val aar = layout.projectDirectory.file("libs/libv2ray.aar").asFile
    val isWindows = System.getProperty("os.name").startsWith("Windows", ignoreCase = true)
    val gitBash = listOf(
        File(System.getenv("ProgramFiles") ?: "C:/Program Files", "Git/bin/bash.exe"),
        File("C:/Program Files (x86)/Git/bin/bash.exe"),
    ).firstOrNull(File::isFile)
    val shell = if (isWindows) gitBash?.absolutePath ?: "bash" else "bash"

    inputs.files(
        script,
        patches.resolve("androidlibxray-socket-protector.patch"),
        patches.resolve("xray-dialer-socket-protector.patch"),
    )
    inputs.property("androidArch", System.getenv("ANDVPN_ANDROID_ARCH") ?: "all")
    outputs.file(aar)
    doFirst {
        if (isWindows && gitBash == null) {
            throw GradleException("Git Bash is required to build libv2ray on Windows.")
        }
        aar.parentFile.mkdirs()
        logger.lifecycle("Building socket-protected libv2ray.aar from pinned sources...")
    }
    environment("JAVA_HOME", System.getProperty("java.home"))
    commandLine(shell, script.absolutePath)
}

val buildLibopenconnect by tasks.registering(Exec::class) {
    // The script does nothing when the pinned library is already there.
    commandLine("bash", rootProject.file("../scripts/build-libopenconnect.sh").absolutePath)
}

tasks.named("preBuild") {
    dependsOn(buildLibv2ray, buildLibopenconnect)
}
