# Ciberseguridad, Hardening y Mínimo Privilegio (Fase 7)

## 1. Almacenamiento del PIN
- La aplicación ya no usa contraseñas estáticas en el código fuente.
- Utiliza `flutter_secure_storage` para guardar el PIN administrativo del padre en el **Keystore** (Android) o **Keychain** (iOS). 
- El código de recuperación se guarda en el mismo almacenamiento que el PIN. Se genera con un generador aleatorio seguro (8 caracteres de un alfabeto de 31) y se renueva al usarlo. Ver [copia y recuperación](11_copia_y_recuperacion.md).
- El respaldo por hardware depende de la plataforma y el dispositivo; no se ha certificado en esta revisión.
- El flujo inicial configura el PIN tras crear el perfil. Si un arranque interrumpido deja perfiles sin PIN, SplashScreen recupera ese paso antes de la selección de perfiles.

## 2. Prevención Anti-Crash (Integridad de Archivos)
- Se inyectó una rutina silenciosa en `IsarRepository` (`obtenerPictogramasPorTablero`) que verifica la existencia de archivos físicos en tiempo real mediante `File(ruta).exists()`.
- Si falta un archivo multimedia, la consulta anula temporalmente su ruta en memoria. La interfaz conserva la etiqueta y utiliza un reemplazo visual. Los errores de decodificación se manejan en los widgets de imagen; File.exists no detecta por sí solo corrupción.

## 3. Sandboxing y Permisos (Mínimo Privilegio)
- El `AndroidManifest.xml` fue limpiado exhaustivamente.
- El manifiesto fuente solicita `INTERNET` para ARASAAC y `RECORD_AUDIO`, que solo se pide al grabar una voz. Las [fotos](12_fotos_y_voces.md) no requieren permisos. También declara visibilidad de servicios TTS, que no es un permiso de grabación. El manifiesto final incluye declaraciones de dependencias; debe inspeccionarse al distribuir.
- Al guardar en el `getApplicationDocumentsDirectory()`, aprovechamos el Sandbox del SO, lo que significa que no se requiere autorización externa para leer/escribir.

## 4. Ofuscación de Código Nativo (ProGuard)
- Se habilitó `isMinifyEnabled` y `isShrinkResources` en el `build.gradle.kts`.
- Se configuró `proguard-rules.pro` para proteger las firmas JNI de Isar y Audioplayers. Esto previene que el reductor automático R8 elimine el código C++ necesario, y dificulta sustancialmente la ingeniería inversa.
