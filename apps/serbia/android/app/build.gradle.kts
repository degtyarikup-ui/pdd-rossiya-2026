import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

val signingFile = System.getenv("SERBIA_KEY_PROPERTIES")?.let { file(it) }
    ?: rootProject.file("key.properties")
val credentials = Properties()
if (signingFile.isFile) signingFile.inputStream().use(credentials::load)

android {
    namespace = "rs.pdd.pdd_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }
    kotlinOptions { jvmTarget = "17" }
    defaultConfig {
        applicationId = "rs.pdd.pdd_app"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }
    signingConfigs {
        create("upload") {
            if (signingFile.isFile) {
                storeFile = signingFile.parentFile.resolve(credentials.getProperty("storeFile"))
                storePassword = credentials.getProperty("storePassword")
                keyAlias = credentials.getProperty("keyAlias")
                keyPassword = credentials.getProperty("keyPassword")
            }
        }
    }
    buildTypes {
        debug { applicationIdSuffix = ".dev" }
        release { signingConfig = signingConfigs.getByName("upload") }
    }
}
dependencies { coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4") }
flutter { source = "../.." }

val checkBoundaries = tasks.register<Exec>("checkAppBoundaries") {
    val props = Properties()
    rootProject.file("local.properties").inputStream().use(props::load)
    workingDir(rootProject.projectDir.parentFile.parentFile.parentFile)
    commandLine("${props.getProperty("flutter.sdk")}/bin/dart", "tools/multi_app/check_boundaries.dart")
}
tasks.named("preBuild") { dependsOn(checkBoundaries) }
