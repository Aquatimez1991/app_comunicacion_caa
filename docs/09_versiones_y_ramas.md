# Versiones y ramas

El historial remoto inicial contenía un único README. Al publicar el proyecto se conservó ese commit y se añadieron dos estados del código disponibles localmente. Los commits de importación se crearon en esta publicación; no representan fechas históricas del desarrollo.

## Ramas

| Rama | Contenido | Uso |
| --- | --- | --- |
| `main` | Estado actual del comunicador: rediseño, plantillas, preferencias, voz del dispositivo y bloqueo por perfil | Base de trabajo revisada |
| `version/base-previa-redisenio` | Código Flutter y documentación de la copia anterior al rediseño, con plataforma reconstruida | Consultar y comparar la base conservada |
| `version/comunicador-redisenado` | Mismo estado que `main` al publicar, con tableros y bloqueo | Conservar el punto de partida previo a la prueba de clonación |
| `experiment/clonacion-voz` | Creada desde la versión actual; trabajo local de autorización/captura y banco de evaluación, sin clonación integrada en el tablero | Evaluar la factibilidad de la voz personalizada |

La copia anterior contiene 34 archivos respaldados de `lib`, `docs`, `test`, `pubspec.yaml`, `pubspec.lock` y `README.md`, verificados por SHA256 antes de la normalización de saltos de línea de Git. Su plataforma se reconstruyó con el scaffold local disponible. Ver [procedencia y límites](00_procedencia_base.md). No se reconstruyen etapas intermedias que no cuentan con una copia completa guardada.

Estos nombres identifican puntos de trabajo, no publicaciones en una tienda. `pubspec.yaml` conserva `1.0.0+1`; no se asignan números de versión adicionales sin una publicación correspondiente.

## Empezar después la prueba de voz

Primero comprobar que no haya cambios locales pendientes:

```powershell
git status
git fetch origin
git switch experiment/clonacion-voz
```

En otro clon, si todavía no existe la rama local:

```powershell
git switch --track origin/experiment/clonacion-voz
```

Mantener `version/comunicador-redisenado` como referencia. Trabajar y registrar los ensayos de modelos en `experiment/clonacion-voz`. La decisión de incorporar el resultado a `main` se toma después de evaluar el español, el tiempo hasta el primer audio, memoria, tamaño, cancelación, funcionamiento sin red y licencia del modelo concreto. Esta publicación no añade modelos, muestras de voz ni servicios externos.

## Verificación y archivos locales

El punto de partida publicado tiene 33 pruebas aprobadas, análisis sin incidencias y un APK debug construido con Flutter 3.38.1, Dart 3.10.0 y JDK 17. El avance local del experimento y sus verificaciones separadas están registrados en [experimento de voz](10_experimento_clonacion_voz.md). Los límites del ensayo de bloqueo nativo están registrados en [QA](07_optimizacion_qa.md). La base antigua no se volvió a compilar ni probar durante su importación. La suite visual actual usa Arial instalado en Windows; no se acredita su ejecución en Linux o macOS.

Git excluye `.artifacts`, compilaciones, cachés, configuración local del IDE, rutas de SDK, archivos de firma y datos de ejecución. Las capturas publicadas muestran perfiles ficticios. Los pictogramas conservan su [atribución y condiciones](../assets/pictograms/CREDITOS.md).

Al cambiar entre las ramas con dependencias distintas, ejecutar `flutter pub get`. Para compilar o ejecutar el proyecto usar Flutter y la entrada `lib/main.dart`. La selección de JDK del usuario y los SDK registrados en Android Studio pertenecen al equipo, no a una rama Git; consultar [compilación](08_empaquetado_despliegue.md).
