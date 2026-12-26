# Verificación del rediseño

## Cobertura automatizada

- Conservación del orden visual anterior, huecos y adición de nuevas casillas al final.
- Separación entre carpeta y mensaje, conservación de frase al navegar, repeticiones deliberadas, limpiar/deshacer, ayuda y descanso.
- Modalidad directa, error de tablero ausente y preferencias por perfil recuperables desde copia.
- Cancelación de voz pendiente y finalizaciones obsoletas usando un backend de prueba. No equivale a probar un motor TTS físico.
- Isar nativo real en directorios temporales: instalación repetida sin duplicados, conservación de símbolos originales, ausencia de datos parciales ante recursos ausentes, conflictos y enlaces hacia otros perfiles.
- Existencia, decodificación y atribución de todos los símbolos de las plantillas y respeto de las variantes fijadas.
- Widgets en teléfono vertical, tablet horizontal, teléfono horizontal y texto ampliado. Comprobaciones de objetivos táctiles Android, etiquetas y contraste en los escenarios de escala normal.
- Vista previa de plantillas y cancelación sin instalación.

Las capturas de widgets son evidencias de pruebas con datos ficticios. Las hojas de recursos se generan mediante el motor Flutter. La prueba visual usa Arial del equipo Windows para disponer de texto legible; no se incorpora esa fuente a la aplicación. Las capturas y copias de trabajo quedan en .artifacts, ignorado en Git.

## Revisión Android

Se construye un APK debug con JDK 17. Las pruebas manuales utilizan un emulador vacío del proyecto y un perfil ficticio. El emulador personal protegido por PIN no se utiliza como entorno de datos de prueba. Los resultados concretos y límites se registran al cerrar la verificación.

## Resultados registrados el 30 de octubre de 2026

- Analizador Flutter: sin incidencias.
- Suite de 24 pruebas: aprobada. El registro local está en .artifacts/redesign-qa/tests-final.log.
- APK debug compilado con JDK 17, instalado y abierto en un emulador aislado Android 13/API 33.
- Alta del perfil ficticio DemoQA, configuración de PIN y verificación de acceso adulto antes de editar un perfil vacío.
- Modo avión confirmado por Android: instalación de Vida cotidiana con 166 casillas añadidas, 0 existentes u omitidas. Los símbolos se mostraron desde archivos locales.
- Revisión visual de la vista previa, preferencias y comunicador en teléfono y dimensiones equivalentes a tablet horizontal. Se comprobó construcción de mensaje y acceso a Detener voz; no se acredita calidad audible ni disponibilidad offline del motor TTS.
- Actualización del APK y recuperación del perfil y sus pictogramas locales.
- Esquemas generados de Isar sin cambios respecto a la copia inicial.

Capturas con datos ficticios: [teléfono](previews/comunicador-telefono.png), [tablet emulada](previews/comunicador-tablet.png), [plantilla](previews/plantilla-vida-cotidiana.png).

APK de revisión: build/app/outputs/apk/debug/app-debug.apk.
SHA256: C03324539BA947D4270EBA4CD0534BC2B47E16DEF8DE51F3CD3533CF00455F20.

## Pendientes de evaluación

Comprobar en el dispositivo final TalkBack, entrada por apoyos aplicables, voz y volumen reales, motor/idioma en modo avión, restricciones de kiosco y rendimiento con el catálogo real. No se afirman latencia cero, tasas de mejora, conformidad completa de accesibilidad ni eficacia clínica. La comprensión y comodidad individuales requieren evaluación participativa accesible y voluntaria.


## Bloqueo por perfil

La revisión del bloqueo añade `lockOnBoard` a las preferencias JSON, con valor inicial activado para perfiles existentes. No modifica el esquema Isar, vocabulario ni posiciones. El adulto puede desactivarlo y guardar; se aplica al volver al tablero. El bloqueo nativo se solicita solo en el comunicador y se libera tras un PIN válido.

- Suite ampliada: 33 pruebas aprobadas, incluyendo separación de preferencias, salida adulta serializada con una entrada pendiente, desactivación, cancelación de fijación sin nuevas solicitudes, error de consulta sin estado obsoleto, distinción fijación/bloqueo completo, interruptor adulto y validación de PIN.
- Analizador Flutter: sin incidencias.
- Compilación habitual `flutter build apk --debug --no-pub`: correcta con JDK 17.
- APK: `build/app/outputs/flutter-apk/app-debug.apk`.
- SHA256: `30C9C279F75594C8A2495AD612DC8AB4B5A4F590C37F5BC972516AB49BD8CFDA`.
- Registros locales: `.artifacts/redesign-qa/tests-board-lock.log`, `analyze-board-lock.log` y `build-board-lock.log`.

La configuración de un dispositivo dedicado real y la validación de sus gestos, TalkBack y recuperación adulta requieren comprobarse en el equipo final. Ver [instrucciones y límites del bloqueo](05_seguridad_kiosk_mode.md).

Prueba nativa adicional: APK instalado y actualización conservando el perfil ficticio LockQA. El emulador aislado Android 13 aceptó `dpm set-device-owner` para `CommunicatorDeviceAdminReceiver`. No se llegó a acreditar el comportamiento de Inicio/Recientes ni la vuelta adulta en Lock Task real: la inspección gráfica del emulador se bloqueó y devolvió `null root node` incluso después de reiniciarlo con otro backend gráfico. Las comprobaciones de activación/salida se acreditan en pruebas automatizadas con backend simulado, no como validación del dispositivo final. El emulador personal del usuario no se aprovisionó ni se utilizó para estos cambios.

## Copia de seguridad y PIN, 25 de diciembre de 2026

- Analizador sin incidencias y 53 pruebas aprobadas, 14 de ellas nuevas. Cubren la restauración en otra base de datos y otra carpeta, espacios reservados, archivos dañados o ajenos, fallo a mitad de la restauración, voz ausente, cambio y recuperación del PIN.
- `flutter build apk --debug --no-pub`: correcto.
- Emulador temporal Android 13, 1280×800, perfil ficticio: PIN y código, recuperación con el código, plantilla Inicio esencial, copia en Descargas (498.261 bytes, 57 casillas), borrado de datos de la aplicación, restauración y apertura del tablero con sus imágenes. También cancelar el guardado, rechazar un archivo ajeno y abrir el selector tras salir de la pantalla fijada.

Pendiente: repetirlo en la tablet real con Android 11, guardar en USB o en la nube y comprobarlo en un dispositivo dedicado con bloqueo completo.

## Fotos propias y voz familiar, 25 de diciembre de 2026

Fallo anterior corregido: desde el rediseño, **Editar** un pictograma existente y **crear una carpeta** terminaban siempre en «No se pudo guardar». El editor leía un enlace de Isar dentro de la transacción. No había ninguna prueba que guardara desde esa pantalla; ahora la hay.

- Analizador sin incidencias y 71 pruebas aprobadas, 18 de ellas nuevas. Cubren la eliminación de la ubicación, el giro de la foto, frases con grabaciones y voz del dispositivo, detener a mitad, archivo dañado, dispositivo sin voz, locuciones antiguas que no deben sonar, borrado de archivos sustituidos, copia y restauración, editor y diálogo de grabación.
- Emulador temporal Android 13, 1280×800, perfil ficticio: foto con la cámara; foto de la galería con GPS, guardada derecha y sin metadatos; permiso de micrófono denegado y concedido; tope de 10 segundos; escuchar, sustituir y detener una grabación; frase «Quiero» + grabación, con 25 ms entre ambas.
- Cierre forzado de la aplicación con la cámara abierta: la foto se recuperó al volver al editor. El original que deja la cámara en la caché se borra al recuperarla.
- Copia guardada en Descargas, borrado de datos y restauración: la foto y la voz volvieron, y la grabación sonó en el tablero. Al retirar el pictograma se borraron sus dos archivos y ninguno más.

El micrófono del emulador graba silencio y no se usó altavoz: quedan sin comprobar la calidad y el volumen de la grabación frente a la voz del dispositivo. Hay que escucharlo en la tablet real.

## Mi día, 26 de diciembre de 2026

- Analizador sin incidencias y 106 pruebas aprobadas, 35 de ellas nuevas. Cubren avanzar y deshacer, cambio de fecha, «Hoy no», cambios solo de hoy, un solo día por cada día de la semana, voz familiar, toque repetido, archivo ilegible, retirar un pictograma usado, copia y restauración, copias anteriores y el panel del adulto.
- La vista del niño se comprueba en seis tamaños, también con el texto al doble. En todos, ni los apoyos ni «Terminé» y «Deshacer» cambian de sitio al pedir ayuda.
- Emulador temporal Android 13, 1280×800, perfil ficticio con Vida cotidiana: actualización desde la versión anterior sin perder el tablero, ejemplo, «Hoy no», doble toque en «Terminé», reinicio, vertical y horizontal, copia en Descargas, borrado de datos y restauración. Tuki Juegos lee la copia nueva.

Dos fallos encontrados en el emulador y corregidos: el mensaje de «Ayuda» reducía la altura y movía los botones del día, y «Hoy no» ocupaba una fila que dejaba pequeñas las imágenes.

El emulador se usó sin sonido: falta escuchar las frases en la tablet real y ver si el niño entiende «Ahora» y «Después».

## Mensaje compacto en horizontal, 26 de diciembre de 2026

En la tablet tumbada (961×601) la barra del mensaje baja de 204 a 104 píxeles lógicos y el aviso de bloqueo deja de ocupar una línea: se ve algo más de una fila y media de casillas, donde antes se veía una. El tamaño, el orden y la columna de cada casilla no cambian; todas suben a la vez.

- Analizador sin incidencias y 114 pruebas aprobadas, 8 de ellas nuevas. En cuatro tamaños horizontales comprueban que las casillas, Hablar, Limpiar, Ayuda y el candado no se mueven al añadir palabras, pedir ayuda, descansar, limpiar, deshacer o quitar.
- Fallo anterior corregido: en una frase larga, la palabra recién añadida quedaba fuera de la vista.
- Emulador con la medida de la tablet (1280×800, 961×601 lógicos): actualización sobre la versión anterior con el tablero intacto; posiciones de las casillas idénticas al añadir seis palabras, pedir ayuda, descansar, limpiar, deshacer, quitar, hablar y girar. Sin errores de Flutter en el registro.
- Pendiente: probarlo en la tablet física con el niño, sobre todo el cambio de altura de las casillas.

## Apoyos que no mueven nada, 26 de diciembre de 2026

Medido en el emulador con la medida de la tablet, en vertical y con una frase empezada. Antes, Ayuda bajaba las casillas 60 píxeles y Descanso, 116; además, al pasar a «Volver» los apoyos saltaban de dos filas a una y Ayuda cambiaba de sitio. En horizontal la fila de apoyos se corría 15 píxeles. Ahora las casillas y los apoyos conservan la misma posición en todos los pasos, en las dos orientaciones.

- Analizador sin incidencias y 118 pruebas aprobadas. El recorrido que comprueba posiciones se repite en siete tamaños, tres de ellos verticales, y mide también los apoyos durante el descanso. Otra prueba cubre el texto ampliado hasta el 200 % en vertical.
- Fallo corregido: al pasar de Ayuda a Descanso, el recuadro del apoyo tapaba parte de la última palabra de una frase larga.
- Actualización sobre la versión anterior con el tablero intacto y sin errores de Flutter en el registro.
- Pendiente: en teléfonos en vertical, Deshacer no cabe junto a Limpiar y baja las casillas mientras está visible. En la tablet no ocurre.
- Pendiente: con el texto del sistema al 200 %, las etiquetas largas de la frase se cortan, y en pantallas de 320 puntos también las de las casillas. Ya ocurría antes.

## Borrar perfiles y recuperar carpetas, 26 de diciembre de 2026

- Analizador sin incidencias y 145 pruebas aprobadas, 27 de ellas nuevas. Con base de datos real cubren: recuperar en el mismo sitio, carpetas dentro de otras o que se abren entre sí, carpetas de otro perfil o de dueño desconocido, archivos compartidos, un fallo al borrar, y que un perfil nuevo con el mismo ID no herede nada.
- Emulador con la medida de la tablet, perfil ficticio: una carpeta retirada con la versión anterior apareció tras actualizar y se recuperó con su símbolo. Otra, retirada con la nueva, volvió a su sitio. Un PIN erróneo no borró nada; con el correcto no quedó ningún archivo privado del perfil. La copia guardada desde el mismo diálogo lo devolvió con sus 57 casillas y sus tres carpetas. Sin errores de Flutter en el registro.
- Fallo anterior corregido: `eliminarPerfil`, que no se usaba, dejaba guardadas las subcarpetas, las fotos, los días y las preferencias. Se sustituyó por `ProfileContents`.
- Retirar una palabra suelta sigue borrándola: solo se recuperan las carpetas.
