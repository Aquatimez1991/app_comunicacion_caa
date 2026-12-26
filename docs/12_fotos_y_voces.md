# Fotos propias y voz familiar

Ambas están en **Acceso de adulto → Tablero**. Funcionan sin conexión.

## Fotos

En **Editar** o **Añadir pictograma**, junto a la búsqueda de ARASAAC: **Tomar foto** y **Elegir foto**. Sirven también para carpetas.

- La foto se guarda como un JPG nuevo de 800 px como máximo, derecho y sin metadatos. La cámara suele guardar la ubicación dentro de la foto, y el selector de imágenes la copia al reducirla; por eso `preparePhoto` la vuelve a crear en un lienzo limpio.
- No se pide permiso de cámara ni de almacenamiento: Android abre su cámara o su selector.
- Si Android cierra la aplicación mientras la cámara está abierta, al volver al editor aparece **Usar la foto que quedó sin guardar**. No se aplica sola, porque puede ser otro pictograma.

## Voz familiar

Cada pictograma tiene **Grabar voz**, o **Voz grabada** si ya tiene una. Las carpetas no, porque no se dicen.

- Hasta 10 segundos. Se puede escuchar y repetir antes de guardar.
- **Usar la voz del dispositivo** retira la grabación al guardar.
- La grabación suena al tocar la casilla, dentro de una frase y en los apoyos rápidos que usan esa misma palabra.
- En una frase se alternan grabaciones y voz del dispositivo, en orden. Las palabras seguidas sin grabación se dicen juntas.
- Si un archivo falla, esa palabra se dice con la voz del dispositivo. Si el dispositivo no tiene voz en español, las grabaciones siguen sonando.
- El volumen de Preferencias se aplica a las dos voces; la velocidad y el tono, solo a la del dispositivo.
- Si se cambia el mensaje de un pictograma, hay que grabarlo de nuevo. El editor lo recuerda.

Conviene que grabe siempre la misma persona, en un lugar tranquilo, y solo quien esté de acuerdo.

No es la clonación de voz del [experimento](10_experimento_clonacion_voz.md): suena exactamente lo grabado y no se genera ninguna voz.

## Archivos

`custom_media/foto_*.jpg` y `custom_media/voz_*.m4a`, en el espacio privado de la aplicación. Van en la [copia de seguridad](11_copia_y_recuperacion.md) y quedan fuera de la copia automática de Android en la nube: además de ser privadas, podrían superar su límite de 25 MB y dejar sin copia al resto.

Decisiones que conviene mantener:

- Solo suenan los `.m4a`, que es lo que graba la aplicación. Los tableros antiguos pueden conservar locuciones `.mp3` de ARASAAC que nunca se reprodujeron; activarlas cambiaría la voz que el niño conoce.
- Al sustituir o retirar una foto o una voz se borra su archivo, salvo que lo use otro pictograma. Al retirar una carpeta se conserva todo lo que tiene dentro, hasta que se borra para siempre. Los símbolos de ARASAAC no se borran: se comparten entre tableros.
- La grabación temporal vive en la caché y se borra al cerrar el diálogo. Salir de la aplicación descarta la grabación en curso.
