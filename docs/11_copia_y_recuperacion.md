# Copia de seguridad, PIN y borrado de un perfil

Todo está en **Acceso de adulto → Copia y PIN**. Funciona sin conexión.

## Copia de seguridad

**Guardar copia** crea un ZIP con todos los perfiles: tableros, carpetas, orden de las casillas, espacios reservados, imágenes, [fotos y voces grabadas](12_fotos_y_voces.md), días de [«Mi día»](13_mi_dia.md) y preferencias. El adulto elige el destino con el selector de documentos de Android, sin permiso de almacenamiento.

**Restaurar copia** comprueba el archivo completo, muestra qué contiene y pide confirmación. Los perfiles se **añaden**; los existentes no se modifican. Si el nombre ya existe se añade «(copia)». En un dispositivo nuevo, la opción aparece en la primera pantalla y después se crea un PIN.

No se incluyen:

- el PIN ni el código de recuperación;
- la muestra del experimento de voz;
- por dónde va hoy «Mi día»;
- las carpetas retiradas: si quieres guardar alguna, recupérala antes de hacer la copia.

El ZIP **no está cifrado** y contiene nombres, vocabulario, fotos y voces. Debe guardarse en un lugar privado y fuera del dispositivo.

Si la voz elegida no existe en el dispositivo nuevo, se usa la voz en español predeterminada y se avisa. Conservar una voz ausente dejaría el comunicador sin habla.

### Formato

`copia.json` (`format: tuki-tuki-copia`, `version: 1`) y una carpeta `media/`. Las referencias entre tableros y casillas son índices dentro del archivo, no IDs de Isar. En `order`, `null` es un espacio reservado; al restaurar recibe un ID negativo, que Isar nunca asigna a un símbolo.

`day` guarda «Mi día»; en sus actividades, `picture` es `[tablero, casilla]`. Se añadió sin subir `version`: una copia anterior no lo tiene, y Tuki Juegos, que lee estas copias, lo ignora.

Decisiones que conviene mantener:

- `archive` 4.0.9 ignora el parámetro `verify`: el CRC de cada archivo se comprueba en `BackupService.read`.
- Una copia recién creada se vuelve a leer antes de entregarla.
- Los nombres de los archivos restaurados se generan en el dispositivo; no se usa ninguna ruta del ZIP.
- Tableros, perfiles y preferencias se guardan en una sola transacción. Si algo falla, se borran también las imágenes ya copiadas.
- Límite: 100 MB por copia.

## PIN

Al crear el PIN se muestra un **código de recuperación** (`XXXX-XXXX`). En instalaciones anteriores se crea desde Copia y PIN.

- **Cambiar PIN** pide el PIN actual.
- **Olvidé el PIN**, en el diálogo de acceso, pide el código, permite crear otro PIN y muestra un código nuevo. El usado deja de servir.
- Sin PIN y sin código, la única salida es borrar los datos de la aplicación desde Android y restaurar una copia, si existe.

## Borrar un perfil

**Borrar el perfil de…**, al final de Copia y PIN, borra el perfil abierto. El diálogo dice cuánto se pierde, avisa si es el único perfil o si tiene carpetas retiradas, ofrece guardar antes una copia y pide otra vez el PIN. No se puede deshacer; solo queda restaurar una copia.

Se borran sus tableros, sus fotos y voces, «Mi día», sus preferencias y la muestra de la prueba de voz. No cambian los demás perfiles, el PIN ni las copias ya guardadas.

Si no queda ningún perfil, la pantalla de selección ofrece **Restaurar una copia**, también con PIN.
