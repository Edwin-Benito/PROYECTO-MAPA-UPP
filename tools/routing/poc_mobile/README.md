# Valhalla Mobile · PoC Android 3C.2

El proyecto Flutter de este directorio usa un MethodChannel hacia Kotlin. Inicializa Valhalla Mobile 0.6.6 con el tar privado y ejecuta las tres solicitudes de referencia. Conserva los JSON de respuesta y mide 30 cálculos posteriores. El manifiesto elimina el permiso de Internet y la configuración del motor desactiva los tiles remotos. El emulador x86_64 confirmó la lectura del grafo 3.9.3 con el motor 3.9.2. Queda pendiente repetirla en teléfono.

## Artefactos y toolchain

Coloca el AAR y el POM comprobados en `.local/`. Gradle usa el AAR local sin descargar otra copia. El AAR requiere compileSdk 36 y su bytecode es major 65. El prototipo usa API mínima 24, Flutter 3.50, AGP 9.3.1, Gradle 9.5 y Kotlin 2.4.20. D8 36.0.0 convirtió el classes.jar real en un ensayo aislado con Temurin 17.0.21. El prototipo mantiene bytecode objetivo 17. Si el build completo requiere un JDK más reciente, usa `JAVA_HOME=/ruta/al/jdk-21` y antepone su binario al PATH dentro de esta terminal. No uses `flutter config --jdk-dir` para este ensayo. [Compatibilidad AGP](https://developer.android.com/build/releases/agp-9-3-0-release-notes).

El POM local enumera Kotlin stdlib 2.2.10, Core KTX 1.13.1, Moshi Kotlin y adaptadores 1.15.1, modelos Valhalla y de configuración 0.6.0, y OSRM OpenAPI 0.0.10. El build declara esos módulos porque la referencia al AAR local carece de resolución transitiva. Las dependencias usadas en firmas Kotlin van en el classpath de compilación. Gradle puede negociar otras versiones transitivas. Guarda el árbol efectivo. [Scopes reportados](https://github.com/Rallista/valhalla-mobile/issues/122).

Los hashes locales coinciden con los comunicados por el desarrollador. Los metadatos descargados en Ubuntu corroboran el hash del AAR. El siguiente procedimiento permite repetir esa comprobación conservando los binarios actuales. El verificador compara el SHA-256 declarado en el módulo cuando está presente y lista sus variantes.

```bash
cd tools/routing/poc_mobile
set -o pipefail
artifact=https://repo.maven.apache.org/maven2/io/github/rallista/valhalla-mobile/0.6.6/valhalla-mobile-0.6.6
curl -fLsS "$artifact.module" -o .local/valhalla-mobile-0.6.6.module
python3 preflight.py --aar .local/valhalla-mobile-0.6.6.aar \
  --pom .local/valhalla-mobile-0.6.6.pom \
  --module .local/valhalla-mobile-0.6.6.module | tee .local/preflight-published.json
poc_pom_sha=$(curl -fLsS "$artifact.pom.sha256") &&
  printf '%s  %s\n' "$poc_pom_sha" .local/valhalla-mobile-0.6.6.pom | sha256sum --check
```

Para ejecutar el verificador sin red, omite `--module` si ese archivo no está disponible. El locale de Ubuntu puede ser español.

## Compilar y medir APK

Desde la raíz, copiar el wrapper ya versionado por Potro Mapa a la ubicación local ignorada. Ejecutar las compilaciones secuencialmente y conservar cada APK antes de la siguiente.

```bash
cp android/gradle/wrapper/gradle-wrapper.jar tools/routing/poc_mobile/android/gradle/wrapper/
cd tools/routing/poc_mobile
set -euo pipefail
export JAVA_HOME="$HOME/development/jdk17"
export PATH="$JAVA_HOME/bin:$PATH"
mkdir -p .local
python3 prepare.py
python3 -m unittest discover -s tests
flutter pub get
flutter analyze
flutter test

flutter build apk --profile --split-per-abi --target-platform android-arm64
cp build/app/outputs/flutter-apk/app-arm64-v8a-profile.apk .local/arm64-motor.apk
(cd android && ./gradlew :app:dependencies --configuration profileRuntimeClasspath) \
  | tee .local/profileRuntimeClasspath.txt

ORG_GRADLE_PROJECT_pocBaseline=true flutter build apk --profile --split-per-abi --target-platform android-arm64
cp build/app/outputs/flutter-apk/app-arm64-v8a-profile.apk .local/arm64-baseline.apk
python3 inspect_apk.py .local/arm64-motor.apk --baseline .local/arm64-baseline.apk \
  | tee .local/arm64-apk.json
sdk_dir="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Android/sdk}}"
"$sdk_dir/build-tools/36.0.0/zipalign" -c -P 16 -v 4 .local/arm64-motor.apk
"$sdk_dir/build-tools/36.0.0/aapt" dump permissions .local/arm64-motor.apk
```

Compilación separada para el emulador y medición de su variante de referencia:

```bash
flutter build apk --profile --split-per-abi --target-platform android-x64
cp build/app/outputs/flutter-apk/app-x86_64-profile.apk .local/x86_64-motor.apk
ORG_GRADLE_PROJECT_pocBaseline=true flutter build apk --profile --split-per-abi --target-platform android-x64
cp build/app/outputs/flutter-apk/app-x86_64-profile.apk .local/x86_64-baseline.apk
python3 inspect_apk.py .local/x86_64-motor.apk --baseline .local/x86_64-baseline.apk \
  | tee .local/x86_64-apk.json
"${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Android/sdk}}/build-tools/36.0.0/zipalign" \
  -c -P 16 -v 4 .local/x86_64-motor.apk
```

Los APK base usan el mismo Flutter, assets y variante de perfil, sin el puente ni el AAR. `inspect_apk.py` mide el incremento frente al APK base y el tamaño y la alineación de cada biblioteca empaquetada. El ARM64 original mide 133 191 576 bytes y tiene `.debug_*`, `.symtab` y `.strtab`. El stripping diagnóstico sobre una copia temporal dio 7 593 200 bytes y conservó 16 KB. El AAR original permanece intacto. El APK ARM64 del PoC añadió 9 112 430 bytes (~8,69 MiB) frente a su base, dentro del presupuesto provisional de 20 MiB. ARM64 y x86_64 del AAR tienen 16 KB. ARMv7 y x86 quedan fuera de estas compilaciones.

## Validación de teléfono sin red

1. Instala el APK motor por USB. Activa modo avión y comprueba que Wi-Fi esté apagado. La prueba no necesita Valhalla HTTP ni Docker. Mantén el mismo dispositivo para las métricas.
2. Fuerza el cierre y abre el PoC desde ADB. Pulsa **Inicializar motor** una vez. La app captura PSS antes y después del arranque del actor y ejecuta automáticamente las tres rutas, con la primera latencia desde inicialización sin espera manual.
3. Pulsa **Probar errores**, **Medir 30 cálculos** y **Guardar informe JSON**. El negativo de grafo incompatible comprueba el rechazo de la metadata de prueba. Los negativos de conectividad sin fixture adecuado quedan omitidos. Si falla la apertura o el cálculo, exporta el informe con el error nativo exacto.
4. Extrae el informe, compara con las referencias y guarda PSS y tamaño del paquete instalado. Si la ruta difiere, superpón ambas trazas en la red OSM provisional y revisa accesos, restricciones y continuidad.

```bash
adb devices -l
adb -d install -r .local/arm64-motor.apk
adb -d shell getprop ro.product.cpu.abilist
adb -d shell getconf PAGE_SIZE
adb -d shell settings get global airplane_mode_on
adb -d shell am force-stop com.potromapa.routingpoc
adb -d shell am start -n com.potromapa.routingpoc/.MainActivity
# Después de pulsar los botones del paso 3
adb -d pull /sdcard/Android/data/com.potromapa.routingpoc/files/routing-report.json .local/routing-report.json
adb -d shell dumpsys meminfo com.potromapa.routingpoc > .local/meminfo.txt
adb -d shell pm path com.potromapa.routingpoc > .local/installed-paths.txt
python3 ../poc/compare.py .local/routing-report.json | tee .local/comparison.json
```

Registra el tamaño de instalación desde Ajustes → Aplicaciones → Potro Routing PoC → Almacenamiento. La app guarda PSS en KiB antes de inicializar, después de iniciar, después de las rutas y a ambos lados de los 30 cálculos. Una prueba de páginas de 16 KB requiere ejecución real con `getconf PAGE_SIZE` igual a 16384. [Guía de Android](https://developer.android.com/guide/practices/page-sizes).

En el sandbox, Gradle se detuvo por su lock de solo lectura y, al invocar la distribución directamente con directorio escribible, por restricciones de sockets. ADB también quedó bloqueado. Véanse los resultados de análisis y pruebas en [NAVEGACION_OFFLINE.md](../../../docs/arquitectura/NAVEGACION_OFFLINE.md#9-prototipo-android-implementado).


## Resultado en el emulador

El informe local de Android 14 x86_64 (API 34, páginas de 4096 bytes)
registró modo avión y ausencia del permiso Internet. Las tres rutas
coincidieron con los resultados HTTP. El benchmark de 30 cálculos
registró p50 de 0,675311 ms y p95 de 3,542542 ms. El incremento de PSS
entre la lectura inicial del proceso y la lectura externa final fue de
~41,09 MiB. Cinco negativos devolvieron el error esperado.
`no_route` quedó omitida. El caso `graph_incompatible` comprueba
metadatos. El desarrollador compiló con Java 17 y observó una advertencia
de futura migración a Built-in Kotlin. Conserva los informes en `.local/`.

Consulta [los resultados completos](../../../docs/arquitectura/NAVEGACION_OFFLINE.md#10-resultados-consolidados-de-3c2)
y [los comandos de la app principal](../../../ROUTING_ENGINE.md#fase-3c3--motor-android-offline-experimental).
`prepare.py --android-assets DIRECTORIO` prepara únicamente el tar, su
manifiesto y la configuración para Gradle en la fase 3C.3. La app
principal conserva sus permisos de red.
Los dos APK `potro-mapa-*-x86_64-debug.apk` guardados en `.local/`
pertenecen a la app principal. Sus hashes y resultados de 3C.3 están en
[la matriz de evidencia](../../../ROUTING_ENGINE.md#evidencia-y-criterios-de-cierre).
Las métricas de este README corresponden al PoC.
