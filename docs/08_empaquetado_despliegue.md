# Compilación y distribución

La aplicación conserva la marca Tuki Tuki y sus recursos de icono/splash. Esta revisión modifica interfaz, recursos de plantillas, preferencias y pruebas; no acredita una publicación en tienda.

## Entorno local

Flutter 3.38.1, Dart 3.10.0. Android compileSdk 36; minSdk lo resuelve Flutter (24 en el APK debug revisado). El min_sdk_android de flutter_launcher_icons solo configura la herramienta de iconos y no sustituye el minSdk del proyecto.

En este equipo se configuró Flutter de forma persistente para usar el JDK 17 instalado. Esta preferencia de Flutter se aplica a todos los proyectos del usuario:

```powershell
C:\flutter\bin\flutter.bat config --jdk-dir="C:\Program Files\Java\jdk-17"
C:\flutter\bin\flutter.bat doctor -v
C:\flutter\bin\flutter.bat build apk --debug --no-pub
```

Android Studio: abrir la raíz del proyecto, usar el JDK de proyecto y de Gradle `17` y ejecutar la configuración Flutter `main.dart`. La configuración local del módulo Android apunta al SDK Android 36 instalado. Después de cambios de JDK, cerrar y reabrir el proyecto y sincronizar Gradle si se solicita. Se verificó el comando normal de Flutter sin cambiar JAVA_HOME en el proceso.

Salida de Flutter: build/app/outputs/flutter-apk/app-debug.apk. Compilación debug para revisión local, con recursos incluidos. No se han medido mejoras de tamaño o rendimiento atribuibles a esta revisión.

## Publicación posterior

La configuración release existente conserva signingConfigs.debug. Preparar firma propia y distribución antes de publicar. La ofuscación o reducción de recursos no sustituyen controles de acceso ni acreditan seguridad.

Para cualquier build release posterior, conservar símbolos y comprobar instalación, JNI, pictogramas, TTS y recuperación en el dispositivo objetivo. Las condiciones de los recursos ARASAAC son CC BY-NC-SA y requieren revisar compatibilidad con el uso previsto. Los perfiles y evidencias privadas no deben publicarse en el repositorio.


La compilación por CLI terminó con código 0. La recarga y sincronización visual del IDE quedan pendientes: el servicio de control de ventanas no estaba disponible durante esta corrección.
