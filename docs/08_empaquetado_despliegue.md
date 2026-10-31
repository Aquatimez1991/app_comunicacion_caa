# Fase 8: Empaquetado y Despliegue

Esta fase describe los preparativos finales para la distribución de "Tuki Tuki", asegurando una marca sólida (branding) y un código optimizado para producción.

## 1. Branding: Icono y Splash Screen

Para ofrecer una experiencia profesional desde el inicio, se implementaron paquetes oficiales para sobrescribir los iconos predeterminados de Android/iOS y personalizar la pantalla de carga (Splash Screen).

### Paquetes utilizados (`pubspec.yaml`)
- `flutter_launcher_icons`: Reemplaza el ícono nativo de la app.
- `flutter_native_splash`: Crea la pantalla de carga instantánea mostrada por el sistema operativo antes de renderizar Flutter.

### Configuración
```yaml
flutter_launcher_icons:
  android: "launcher_icon"
  ios: true
  image_path: "assets/images/tukan_logo.jpg"
  min_sdk_android: 21

flutter_native_splash:
  color: "#4A90E2"
  image: "assets/images/tukan_logo.jpg"
  android: true
  ios: true
```

**Comandos de Generación (Ejecutados):**
```bash
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

## 2. Supresión de Logs en Producción (AppLogger)

Para prevenir la fuga de información (rutas, trazas de errores y mensajes internos) en la versión de producción (logcat de Android), se creó un Singleton estático: `AppLogger`.

- **Ubicación:** `lib/core/utils/logger.dart`
- **Funcionamiento:** Envuelve `debugPrint` bajo una validación de la constante global `kDebugMode`. Si la aplicación se ejecuta en modo `Release` (Producción), todos los logs son ignorados automáticamente, protegiendo así la privacidad de la aplicación.

## 3. Instrucciones de Compilación (Producción)

Para generar el archivo instalable final (.apk), es fundamental aplicar las mejores prácticas: separación por arquitectura (Split per ABI) y Ofuscación del código (para evitar ingeniería inversa de nuestras medidas de seguridad y Kiosk Mode).

**Comando Exacto de Compilación (Release):**
```bash
flutter build apk --split-per-abi --obfuscate --split-debug-info=build/app/outputs/symbols
```

### Explicación de los Flags:
1. `--split-per-abi`: Genera 3 archivos APK separados (para arm64-v8a, armeabi-v7a y x86_64). Esto reduce el peso total de la app descargada en más del 40%, ya que cada dispositivo instala solo la versión de su procesador.
2. `--obfuscate`: Oculta el código fuente original de Flutter y Dart, renombrando variables, clases y métodos. Esto hace que el código sea ilegible para posibles herramientas de descompilación.
3. `--split-debug-info`: Obligatorio al usar ofuscación. Extrae los símbolos de depuración en una carpeta local (`build/app/outputs/symbols`) en caso de necesitar rastrear un error reportado por Crashlytics o Google Play Console.
