plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

val baseline = providers.gradleProperty("pocBaseline").map(String::toBoolean).orElse(false)
android {
    namespace = "com.potromapa.routingpoc"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    defaultConfig {
        applicationId = namespace
        minSdk = 24
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets["main"].java.srcDir(
        if (baseline.get()) "src/baseline/kotlin" else "src/motor/kotlin"
    )

    buildTypes {
        release { signingConfig = signingConfigs.getByName("debug") }
    }
}

kotlin {
    compilerOptions { jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17 }
}

flutter { source = "../.." }

dependencies {
    if (!baseline.get()) {
        val aar = rootProject.file("../.local/valhalla-mobile-0.6.6.aar")
        check(aar.isFile) { "Falta el AAR verificado en .local. Consulta README.md." }
        implementation(files(aar))
        // Scope de compilación para los tipos de la API pública del AAR.
        implementation("org.jetbrains.kotlin:kotlin-stdlib:2.2.10")
        implementation("io.github.rallista:valhalla-models:0.6.0")
        implementation("io.github.rallista:valhalla-models-config:0.6.0")
        implementation("com.squareup.moshi:moshi-kotlin:1.15.1")
        implementation("com.squareup.moshi:moshi-adapters:1.15.1")
        runtimeOnly("androidx.core:core-ktx:1.13.1")
        runtimeOnly("com.stadiamaps:osrm-openapi:0.0.10")
    }
}
