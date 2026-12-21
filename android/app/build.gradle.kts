import java.security.KeyStore
import java.security.PrivateKey
import java.security.cert.X509Certificate
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Chỉ kiểm tra khóa khi chạy tác vụ release. Máy dev vẫn chạy debug bình thường.
val signingFile = rootProject.file("key.properties")
val releaseKeys = Properties()
val signingLoaded = runCatching {
    signingFile.reader(Charsets.UTF_8).use { releaseKeys.load(it) }
}.isSuccess
val uploadKey = releaseKeys.getProperty("storeFile")?.takeIf { it.isNotBlank() }?.let { rootProject.file(it) }
val uploadAlias = releaseKeys.getProperty("keyAlias")
val storeSecret = releaseKeys.getProperty("storePassword")
val keySecret = releaseKeys.getProperty("keyPassword")

val verifyReleaseSigning by tasks.registering {
    group = "verification"
    description = "Kiểm tra upload keystore Android trước khi build release."
    doLast {
        check(signingLoaded) { "Thiếu hoặc không đọc được android/key.properties. Xem README.md." }
        val missing = listOf("storeFile", "keyAlias", "storePassword", "keyPassword")
            .filter { releaseKeys.getProperty(it).isNullOrBlank() }
        check(missing.isEmpty()) { "Thiếu trường trong android/key.properties: ${missing.joinToString()}" }
        val file = requireNotNull(uploadKey)
        check(file.isFile) { "Không tìm thấy keystore. Kiểm tra storeFile trong android/key.properties." }
        check(!file.name.equals("debug.keystore", true) &&
            !uploadAlias.equals("androiddebugkey", true)) { "Không dùng khóa debug cho release." }
        // Kiểm tra cả chứng chỉ để tránh dùng nhầm keystore debug đã đổi tên.
        val cert = runCatching {
            val store = KeyStore.getInstance(file, storeSecret.toCharArray())
            require(store.getKey(uploadAlias, keySecret.toCharArray()) is PrivateKey)
            store.getCertificate(uploadAlias) as X509Certificate
        }.getOrElse {
            throw GradleException("Không mở được khóa ký. Kiểm tra keystore, alias và mật khẩu.")
        }
        check(!cert.subjectX500Principal.name.contains("CN=Android Debug", ignoreCase = true)) {
            "Không dùng chứng chỉ Android Debug cho release."
        }
        cert.checkValidity()
    }
}

// Áp dụng cho cả devRelease và prodRelease, kể cả khi chưa có keystore.
tasks.matching {
    (it.name.startsWith("pre") && it.name.endsWith("ReleaseBuild")) ||
        (it.name.startsWith("validateSigning") && it.name.endsWith("Release"))
}.configureEach { dependsOn(verifyReleaseSigning) }

android {
    namespace = "com.moniva.sourceBase"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Bắt buộc cho flutter_local_notifications v21+
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.moniva.sourceBase"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Dùng cùng tên với scheme Xcode, giữ nguyên applicationId của dự án.
    flavorDimensions += "environment"
    productFlavors {
        create("dev") { dimension = "environment" }
        create("prod") { dimension = "environment" }
    }

    signingConfigs {
        create("release") {
            storeFile = uploadKey
            storePassword = storeSecret
            keyAlias = uploadAlias
            keyPassword = keySecret
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
