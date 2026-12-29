import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Yayın imzası. Bilgiler android/key.properties dosyasından okunur; bu dosya ve
// anahtarın kendisi depoya girmez (.gitignore). Nasıl hazırlanacağı: YAYIN.md
val imzaDosyasi = rootProject.file("key.properties")
val imza = Properties().apply {
    if (imzaDosyasi.exists()) imzaDosyasi.reader(Charsets.UTF_8).use { load(it) }
}

fun imzaBilgisi(ad: String): String? = imza.getProperty(ad)?.trim()?.ifEmpty { null }

// İmza ayarındaki sorun; her şey tamamsa null.
val imzaSorunu: String? = run {
    if (!imzaDosyasi.exists()) return@run "android/key.properties dosyası yok."
    val eksikler = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
        .filter { imzaBilgisi(it) == null }
    if (eksikler.isNotEmpty()) {
        return@run "android/key.properties içinde eksik: ${eksikler.joinToString()}."
    }
    val anahtar = rootProject.file(imzaBilgisi("storeFile")!!)
    if (!anahtar.isFile) {
        return@run "Anahtar dosyası bulunamadı: $anahtar (storeFile yolunda \\ yerine / kullan)."
    }
    null
}

android {
    namespace = "com.nettutucu.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // DEĞİŞTİRİLMEZ: değişirse telefon bunu başka bir uygulama sayar, kayıtlar eskisinde kalır.
        applicationId = "com.nettutucu.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (imzaSorunu == null) {
            create("release") {
                storeFile = rootProject.file(imzaBilgisi("storeFile")!!)
                storePassword = imzaBilgisi("storePassword")
                keyAlias = imzaBilgisi("keyAlias")
                keyPassword = imzaBilgisi("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Hata ayıklama imzasına bilerek düşülmez: o imzayla dağıtılan APK
            // sonradan asıl anahtarla imzalanan sürümle güncellenemez.
            signingConfig = signingConfigs.findByName("release")
        }
    }
}

// İmza hazır değilse yayın derlemesi başlamadan durur; hata ayıklama
// derlemesi (flutter run) etkilenmez.
gradle.taskGraph.whenReady {
    val yayinDerlemesi = allTasks.any { it.project == project && it.name == "preReleaseBuild" }
    if (imzaSorunu != null && yayinDerlemesi) {
        throw GradleException("Yayın derlemesi imzalanamıyor. $imzaSorunu Adımlar: YAYIN.md")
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
