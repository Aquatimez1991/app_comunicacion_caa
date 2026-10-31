# Integración ARASAAC y Manejo de Archivos

## Búsqueda y Descarga
- La app consume la API abierta de ARASAAC: `https://api.arasaac.org/api`.
- Se buscan palabras o conceptos que devuelven identificadores.
- Con los identificadores, se generan URLs para descargar el pictograma (PNG) y la locución (MP3).

## Persistencia Física
- Herramientas: `dio` (para descargas en streams o directas) y `path_provider` (para obtener `getApplicationDocumentsDirectory`).
- Todos los recursos multimedia descargados se guardan en carpetas organizadas dentro del almacenamiento privado de la app.
- Luego, las rutas absolutas de estos archivos se asocian y guardan en el modelo `Pictograma` en Isar.
