import java.security.MessageDigest

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val offlineMode = providers.gradleProperty("valhallaOffline").orElse("off").get()
require(offlineMode in setOf("off", "maven", "local")) {
    "valhallaOffline debe ser off, maven o local"
}
val includesOffline = offlineMode != "off"
val repoDir = rootProject.projectDir.parentFile
val routingTools = repoDir.resolve("tools/routing/poc_mobile")
val offlineAssets = layout.buildDirectory.dir("generated/potroRoutingAssets")

android {
    namespace = "com.example.potro_mapa"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion
    sourceSets["main"].kotlin.srcDir(
        if (includesOffline) "src/offline/kotlin" else "src/http/kotlin"
    )
    if (includesOffline) {
        sourceSets["main"].assets.srcDir(offlineAssets.get().asFile)
        sourceSets["test"].kotlin.srcDir("src/testOffline/kotlin")
        packaging.jniLibs.excludes.addAll(
            listOf("lib/armeabi-v7a/libvalhalla-wrapper.so", "lib/x86/libvalhalla-wrapper.so")
        )
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.potro_mapa"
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

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

if (includesOffline) {
    val graph = repoDir.resolve("routing/data/graph")
    val prepareRoutingAssets = tasks.register<Exec>("prepareRoutingAssets") {
        commandLine("python3", routingTools.resolve("prepare.py"), "--android-assets", offlineAssets.get().asFile)
        inputs.files(
            routingTools.resolve("prepare.py"), routingTools.resolve("preflight.py"),
            graph.resolve("tiles.tar"), graph.resolve("valhalla.json"), graph.resolve("metrics.json"),
            repoDir.resolve("test/features/mapa/data/fixtures/valhalla_probes.json")
        )
        outputs.dir(offlineAssets)
    }
    tasks.matching { it.name.startsWith("merge") && it.name.endsWith("Assets") }
        .configureEach { dependsOn(prepareRoutingAssets) }
}

dependencies {
    if (includesOffline) {
        if (offlineMode == "local") {
            val aar = routingTools.resolve(".local/valhalla-mobile-0.6.6.aar")
            check(aar.isFile) { "Falta el AAR local de Valhalla Mobile 0.6.6. Consulta ROUTING_ENGINE.md." }
            val verifyAar = tasks.register("verifyLocalValhallaAar") {
                inputs.file(aar)
                doLast {
                    val digest = MessageDigest.getInstance("SHA-256")
                    aar.inputStream().buffered().use { input ->
                        val block = ByteArray(65536)
                        while (true) {
                            val count = input.read(block)
                            if (count < 0) break
                            digest.update(block, 0, count)
                        }
                    }
                    val actual = digest.digest().joinToString("") { "%02x".format(it) }
                    check(actual == "60f8b22c822bc06e3bb1c01b76bd3266845660ea056a601a08238a55617fa2a0") {
                        "SHA-256 inesperado para el AAR local de Valhalla Mobile 0.6.6"
                    }
                }
            }
            tasks.matching { it.name == "preBuild" }.configureEach { dependsOn(verifyAar) }
            implementation(files(aar))
            // Un archivo AAR carece de los metadatos transitivos de Maven.
            implementation("org.jetbrains.kotlin:kotlin-stdlib:2.2.10")
            runtimeOnly("androidx.core:core-ktx:1.13.1")
            runtimeOnly("com.squareup.moshi:moshi-kotlin:1.15.1")
            runtimeOnly("com.squareup.moshi:moshi-adapters:1.15.1")
            runtimeOnly("com.stadiamaps:osrm-openapi:0.0.10")
        } else {
            implementation("io.github.rallista:valhalla-mobile:0.6.6")
        }
        implementation("com.squareup.moshi:moshi:1.15.1")
        testImplementation("junit:junit:4.12")
        // La publicación declara estos tipos de la API en el scope runtime.
        implementation("io.github.rallista:valhalla-models:0.6.0")
        implementation("io.github.rallista:valhalla-models-config:0.6.0")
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
