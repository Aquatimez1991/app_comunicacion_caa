# Procedencia de la base anterior al rediseño

Esta rama se reconstruyó al preparar la publicación del proyecto. No representa un commit histórico recuperado ni una versión publicada previamente.

Los 34 archivos de `lib`, `docs`, `test`, `pubspec.yaml`, `pubspec.lock` y `README.md` proceden de la copia local guardada antes del rediseño. Se verificó que las copias en el directorio de preparación coincidieran por SHA256 con ese respaldo, antes de la normalización de saltos de línea de Git.

El respaldo no contenía las carpetas de plataforma, recursos de marca ni configuración general. Esos archivos se tomaron del proyecto local disponible al publicar. En Android se retiraron el receptor y la consulta TTS añadidos posteriormente y se restauró la actividad Flutter simple conocida. Por ello, esta rama conserva fielmente el código Flutter respaldado, pero no se presenta como una copia binaria completa del proyecto antiguo.

No se ha repetido la compilación ni la suite de pruebas de esta base antigua. Las comprobaciones del rediseño corresponden a la rama actual. Los commits de importación se crean durante esta publicación; no se inventan fechas anteriores.
