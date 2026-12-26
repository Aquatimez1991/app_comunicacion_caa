# Flujos, interfaz y personalización

## Inicio y perfiles

La pantalla inicial prepara uno o varios perfiles. Crear un perfil requiere un alias; el nombre del adulto es opcional. No se solicita diagnóstico. El PIN se configura antes de acceder a la selección de perfiles; si existe un perfil sin PIN tras un inicio interrumpido, el siguiente arranque recupera ese paso.

Un perfil con contenido abre su comunicador. Si está vacío, solicita PIN antes de abrir la administración y su selección de plantillas. Añadir un perfil también requiere acceso adulto cuando ya hay PIN.

## Comunicador

La cabecera identifica el tablero y ofrece inicio, retorno desde subtableros y acceso adulto. La cinta muestra símbolos y etiquetas, Hablar, Quitar último y Limpiar. Deshacer recupera una frase limpiada hasta la siguiente edición; no tiene una cuenta atrás. Navegar a una carpeta conserva la frase y no añade el nombre de la carpeta. La última palabra añadida queda siempre a la vista.

Con la pantalla tumbada, la frase y sus acciones ocupan una sola fila: Hablar a la izquierda; Quitar último y Limpiar a la derecha. Deshacer aparece en el sitio de Quitar último, que solo sobra con la frase vacía; en el de Limpiar, un doble toque desharía lo recién limpiado. El aviso de bloqueo pasa a la cabecera. En vertical, o con el texto del sistema por encima del 150 %, se mantiene la distribución en dos filas.

En cualquier orientación, el apoyo rápido se lee junto a la frase y el aviso de descanso, en la cabecera: pedir ayuda o descansar no desplaza las casillas. El botón Descanso conserva su ancho cuando pasa a decir Volver, y los demás apoyos siguen en su sitio.

Las casillas conservan sus imágenes, etiquetas, colores y orden conocido. El orden visual anterior por color se captura una vez y se guarda por ID. Retirar una casilla deja un hueco. Los símbolos añadidos aparecen al final. Solo la administración puede moverlos explícitamente. Las columnas del diseño anterior se conservan hasta elegir otra distribución; para nuevos perfiles hay preferencias de columnas verticales y horizontales.

**Mi día** aparece en la cabecera cuando hay algún día preparado. Muestra lo que toca ahora y lo que viene después en lugar del tablero; la frase, los apoyos y el acceso adulto se conservan. Ver [Mi día](13_mi_dia.md).

La zona inferior permite Ayuda, No quiero, Descanso y Detener voz. Utiliza símbolos conocidos del perfil cuando están disponibles y, en otro caso, recursos del paquete incluido. Los mensajes rápidos se muestran sin borrar la frase. Descanso expresa la intención de descansar; no oculta la comunicación, impone espera ni sale al sistema.

En altura reducida o con texto ampliado la zona central se desplaza; los apoyos permanecen accesibles. El tamaño del texto del sistema se respeta. Las etiquetas se ajustan en varias líneas y no se reducen con FittedBox. Cada casilla tiene nombre, acción y semántica propia; explorar con TalkBack no activa su mensaje.

## Administración

- Tablero: elegir un tablero del perfil, añadir/editar símbolos y carpetas, comparar resultados ARASAAC, usar fotos propias, grabar la voz de un familiar para cada mensaje, retirar casillas y moverlas con botones. Ver [fotos y voces](12_fotos_y_voces.md). Retirar una carpeta no borra nada: pasa a **Carpetas retiradas**, un botón que aparece cuando hay alguna, y desde allí se recupera o se borra para siempre.
- Plantillas: previsualizar el núcleo, las categorías y sus símbolos antes de añadirlos. Inicio esencial: 57 casillas; Vida cotidiana: 166 casillas, 16 categorías. La instalación es repetible sin duplicados por etiqueta normalizada y conserva conflictos para revisión adulta.
- Mi día: preparar los días de la semana y ajustar el de hoy. Ver [Mi día](13_mi_dia.md).
- Preferencias: frases o comunicación directa, lectura al añadir, texto, movimiento, columnas, voz instalada, volumen y velocidad. Probar voz requiere una acción explícita. Revertir recupera los valores guardados; guardar no cambia el orden de las casillas.
- Copia y PIN: guardar o restaurar una copia de todos los perfiles, cambiar el PIN, ver o crear el código de recuperación y borrar el perfil abierto. Ver [copia y recuperación](11_copia_y_recuperacion.md).

## Estados y recuperación

Carga, tablero vacío, frase vacía/preparada, locución, descanso, imagen ausente, fallo de voz, fallo de lectura y falta de red tienen representación explícita. La frase se conserva ante errores de navegación. Un tablero ausente no recurre al contenido global ni al de otro perfil. Los apoyos siguen disponibles. Cambiar de perfil o enviar la app a segundo plano detiene locuciones y anula solicitudes anteriores.

La modalidad de baja estimulación no silencia la voz de comunicación automáticamente. Las preferencias de volumen son una elección explícita del adulto. La adecuación de símbolos, cantidades y apoyos se revisa con cada persona.
