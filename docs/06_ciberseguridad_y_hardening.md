# Ciberseguridad, Hardening y Mínimo Privilegio (Fase 7)

## 1. Almacenamiento Seguro (Hardware-Backed)
- La aplicación ya no usa contraseñas estáticas en el código fuente.
- Utiliza `flutter_secure_storage` para guardar el PIN administrativo del padre en el **Keystore** (Android) o **Keychain** (iOS). 
- Si no hay un PIN detectado al inicio de la app (`main.dart`), el usuario es forzado a pasar por la pantalla `PinSetupScreen`.

## 2. Prevención Anti-Crash (Integridad de Archivos)
- Se inyectó una rutina silenciosa en `IsarRepository` (`obtenerPictogramasPorTablero`) que verifica la existencia de archivos físicos en tiempo real mediante `File(ruta).exists()`.
- Si un archivo multimedia fue eliminado o corrompido, la app anula la ruta temporalmente en memoria, forzando un ícono de reemplazo y evitando un quiebre de la interfaz (NullPointerException).

## 3. Sandboxing y Permisos (Mínimo Privilegio)
- El `AndroidManifest.xml` fue limpiado exhaustivamente.
- **Único permiso:** `INTERNET` (Solo para las descargas directas a ARASAAC).
- Al guardar en el `getApplicationDocumentsDirectory()`, aprovechamos el Sandbox del SO, lo que significa que no se requiere autorización externa para leer/escribir.

## 4. Ofuscación de Código Nativo (ProGuard)
- Se habilitó `isMinifyEnabled` y `isShrinkResources` en el `build.gradle.kts`.
- Se configuró `proguard-rules.pro` para proteger las firmas JNI de Isar y Audioplayers. Esto previene que el reductor automático R8 elimine el código C++ necesario, y dificulta sustancialmente la ingeniería inversa.
