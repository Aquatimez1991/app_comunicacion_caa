# Tuki Tuki

Ramas y puntos de partida: [versiones conservadas y experimento de voz](docs/09_versiones_y_ramas.md).

En `experiment/clonacion-voz` se prepara una [prueba local con autorización adulta](docs/10_experimento_clonacion_voz.md). La captura experimental se habilita al compilar con `--dart-define=VOICE_LAB_ENABLED=true`; todavía no activa clonación en el tablero.

Comunicador pictográfico Flutter para Android, con perfiles locales, frases y tableros personalizables. El rediseño conserva el vocabulario y el orden conocido de cada perfil y ofrece plantillas editables.

## Uso

1. Crear un perfil con un nombre o alias y establecer el PIN administrativo.
2. Elegir el perfil. Si su tablero está vacío, entrar con PIN para configurarlo.
3. Abrir Plantillas y revisar los símbolos de Inicio esencial (57 casillas) o Vida cotidiana (166 casillas, 16 categorías), o crear el tablero desde Tablero.
4. Las plantillas completan el contenido sin sustituir símbolos ni duplicar etiquetas existentes. Las posiciones de los símbolos anteriores se conservan.
5. En Preferencias se ajustan comunicación directa/frases, lectura al añadir, texto, movimiento, columnas por formato y voz del dispositivo.
6. En Acceso de adulto → Preferencias se puede activar o desactivar Bloquear salida a otras aplicaciones para cada niño. Guardar y volver al tablero aplica la opción. El bloqueo completo requiere un dispositivo dedicado administrado; la fijación personal se puede abandonar desde Android. Ver [configuración del bloqueo](docs/05_seguridad_kiosk_mode.md).
7. En Acceso de adulto → Copia y PIN se guarda una copia de todos los perfiles en un archivo ZIP, se restaura, se cambia el PIN, se consulta el código de recuperación y se borra el perfil abierto. En un dispositivo nuevo, **Restaurar una copia** aparece en la primera pantalla. Ver [copia de seguridad y PIN](docs/11_copia_y_recuperacion.md).
8. En Acceso de adulto → Tablero, cada pictograma admite una foto propia y la voz grabada de un familiar. Ver [fotos y voces](docs/12_fotos_y_voces.md). Las carpetas que se retiran se pueden recuperar en Carpetas retiradas.
9. En Acceso de adulto → Mi día se preparan los días con pictogramas: qué toca ahora y qué viene después. El niño los abre con el botón Mi día. Ver [Mi día](docs/13_mi_dia.md).

La plantilla cotidiana incluye necesidades, conversación, comida y bebida, personas, cómo me siento, cuerpo, higiene, lugares, actividades, acciones, preguntas, tiempo y lugar, describir, objetos, transporte y animales. Es un punto de partida; la selección de contenido y su comprensión requieren revisión individual.

## Desarrollo y verificación

SDK local revisado: Flutter 3.38.1 y Dart 3.10.0. Dependencias fijadas en pubspec.lock. No se añadió otro gestor de estado; se utiliza ChangeNotifier del SDK. flutter_localizations es parte del SDK.

```powershell
C:\flutter\bin\flutter.bat pub get
C:\flutter\bin\flutter.bat analyze --no-pub
C:\flutter\bin\flutter.bat test --no-pub --reporter expanded
```

En este equipo se configuró Flutter de forma persistente para usar el JDK 17 instalado. Esta preferencia de Flutter se aplica a todos los proyectos del usuario:

```powershell
C:\flutter\bin\flutter.bat config --jdk-dir="C:\Program Files\Java\jdk-17"
C:\flutter\bin\flutter.bat doctor -v
C:\flutter\bin\flutter.bat build apk --debug --no-pub
```

Android Studio: abrir la raíz del proyecto, usar el JDK de proyecto y de Gradle `17` y ejecutar la configuración Flutter `main.dart`. La configuración local del módulo Android apunta al SDK Android 36 instalado. Después de cambios de JDK, cerrar y reabrir el proyecto y sincronizar Gradle si se solicita. Se verificó el comando normal de Flutter sin cambiar JAVA_HOME en el proceso.

Salida de Flutter: build/app/outputs/flutter-apk/app-debug.apk. Es un APK de depuración. La configuración release existente todavía utiliza una clave de depuración; la publicación requiere configurar su firma.

## Recursos y datos

Las plantillas incluyen pictogramas originales de ARASAAC. catalog.json registra procedencia y atribución; selection.json fija variantes revisadas cuando el primer resultado de la búsqueda no representaba el mensaje. Ver assets/pictograms/CREDITOS.md. Los recursos están sujetos a CC BY-NC-SA: revisar compatibilidad antes de distribución comercial.

Los tableros y las imágenes preparadas funcionan localmente. La búsqueda ARASAAC necesita conexión; la voz depende del motor y del idioma instalado. No se promete voz sin conexión sin comprobarla en el dispositivo.

Documentación: docs/01_arquitectura_y_stack.md, docs/02_modelado_datos.md, docs/03_flujos_usuario_y_ui.md, docs/04_integracion_arasaac_y_archivos.md, docs/05_seguridad_kiosk_mode.md, docs/06_ciberseguridad_y_hardening.md, docs/07_optimizacion_qa.md y docs/08_empaquetado_despliegue.md.

La revisión técnica no acredita comprensión de símbolos, conformidad completa de accesibilidad ni eficacia clínica. La evaluación participativa y las pruebas en el dispositivo final se informan por separado.

## Capturas del rediseño ejecutado

[Teléfono](docs/previews/comunicador-telefono.png) · [Tablet emulada](docs/previews/comunicador-tablet.png) · [Vista previa de plantilla](docs/previews/plantilla-vida-cotidiana.png).

Datos ficticios de prueba. Pictogramas: Sergio Palao · ARASAAC · Gobierno de Aragón · CC BY-NC-SA.
