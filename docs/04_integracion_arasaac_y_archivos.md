# Pictogramas y recursos locales

## Plantillas incluidas

El catálogo tipado está en features/board_templates/data/default_board_catalog.dart. Incluye un núcleo de 28 palabras y dos puntos de partida editables: Inicio esencial (3 categorías, 57 casillas) y Vida cotidiana (16 categorías, 166 casillas, contando carpetas).

Las consultas e imágenes del paquete se registran en assets/pictograms/catalog.json. selection.json fija variantes verificadas de conceptos ambiguos: petición, rechazo, falta de comprensión, frío corporal, higiene, profesora, sentarse y las comidas del día. No se utilizan imágenes generadas como sustitutos de símbolos conocidos.

El instalador prepara los recursos desde el paquete hacia el directorio privado antes de una única transacción Isar. No necesita red. Añade al final lo que falta, conserva etiquetas e imágenes anteriores y notifica conflictos entre palabras y carpetas. Reaplicar una plantilla no vuelve a crear las mismas casillas.

## Búsqueda manual

ArasaacService.search consulta la API y devuelve una lista tipada. La vista permite comparar símbolos y elegir el significado antes de descargarlos. Diferencia ausencia de resultados de problemas de conexión. Las respuestas se validan, se codifica la consulta y los archivos usan nombres basados en IDs, sin interpolar el texto del usuario como ruta.

Una imagen se descarga a un archivo temporal, se verifica su cabecera PNG y se incorpora al almacenamiento privado. No se guarda base64 en Isar ni se descarga durante un rebuild del comunicador.

## Procedencia y preparación

Autor: Sergio Palao. Procedencia: ARASAAC. Propietario: Gobierno de Aragón. Licencia: CC BY-NC-SA. Se conservan los recursos gráficos originales. CREDITOS.md y el manifiesto mantienen atribución y enlaces de origen. Antes de distribuir comercialmente debe comprobarse la compatibilidad de estos recursos con la distribución prevista.

El script tool/prepare_pictograms.dart prepara el paquete en desarrollo; respeta las selecciones fijadas. Su ejecución puede consultar ARASAAC y escribir assets. No se ejecuta desde la app. Las hojas visuales de inspección se generan en una prueba Flutter con datos públicos y se guardan en .artifacts, fuera de publicación.

## Voz

Los pictogramas incluidos no equivalen a disponer de voz offline. La aplicación usa TTS con una voz seleccionada del dispositivo. Si no puede configurarse el idioma o falla la locución, conserva el mensaje y muestra una recuperación. No cambia de voz silenciosamente. Un pictograma puede tener además una [voz grabada por la familia](12_fotos_y_voces.md). La existencia de voces y su uso en modo avión requieren comprobar el motor real.
