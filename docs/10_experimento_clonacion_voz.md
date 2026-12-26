# Experimento de voz adulta

Trabajo en `experiment/clonacion-voz`. La voz actual del comunicador sigue usando su motor existente. El experimento no añade una voz clonada al tablero infantil: primero se debe comprobar contenido, ejecución Android y comportamiento de la interfaz.

## Estado verificado el 1 de noviembre de 2026

| Etapa | Evidencia | Pendiente |
| --- | --- | --- |
| Autorización y captura | Pantalla adulta, dos confirmaciones inicialmente desmarcadas, permiso de micrófono, WAV mono PCM16, escucha, parada, borrado y exportación manual. El usuario grabó y exportó; el par WAV/autorización importado se verificó | Comprobar en el equipo las interrupciones de captura |
| Integridad del laboratorio | Manifiestos INT8 y FP32 verificados por tamaño y SHA256; diecinueve pruebas Python aprobadas. Muestra real de 15 s, mono PCM16/24 kHz, importada desde el ZIP; autorización, condiciones y hash verificados | Revisar las nuevas variantes diagnósticas |
| Modelo español en computadora | Primera revisión: 36 casos prioritarios, 5 correctos, 22 con cortes y 9 ininteligibles. Segunda revisión con pausa final: 8 ininteligibles, 3 con cortes y 1 pendiente, sin casos marcados correctos. Ambas revisiones verificadas contra sus WAV | Las dos variantes revisadas fallan el criterio de contenido. La comparación FP32 sigue sin evaluación auditiva; las mediciones de computadora no acreditan Android |
| Android físico | Última identificación: Samsung SM-T290, Android 11/API 30, ABI ARM64, MemTotal 1.892.156 kB. El usuario instaló el APK manualmente, grabó y exportó; ADB no está disponible en la última comprobación | Portar y verificar el mismo modelo en ARM64; medir generación real |
| Integración | No activada; variante evaluada rechazada por contenido | Resolver la calidad antes de continuar con inferencia Android e integración |

Los aproximadamente 1,8 GiB visibles en esta tablet están por debajo del objetivo provisional de 4 GB de la investigación. No se declara un mínimo compatible ni un rendimiento aceptable a partir de esa cifra. El tamaño de los pesos no equivale a memoria máxima de ejecución.

La variante con exportación compiló correctamente como APK debug. El análisis Flutter no encontró incidencias y pasaron 39 pruebas Flutter. Las pruebas Flutter simulan guardar y cancelar el selector, conservando la muestra, y bloquean exportar durante la grabación. El usuario exportó y compartió el ZIP real; se importó correctamente y se verificó su contenido. Las diecinueve pruebas actuales del laboratorio Python cubren además integridad, revisión humana, protección de EOS y pausa final con datos sintéticos; no acreditan inteligibilidad.

## Primer ensayo con muestra autorizada

Los archivos personales y los resultados completos permanecen en `.artifacts/voice-lab`, excluido de Git. Se conserva la ejecución original sin sobrescribirla.

| Medida en la computadora | Exportador original | Con protección de EOS inicial |
| --- | ---: | ---: |
| Audios generados | 48 | 48 |
| RSS máxima muestreada del proceso | 2.462.986.240 bytes | 2.433.253.376 bytes |
| Mediana hasta disponer del primer bloque | 119 ms | 125 ms |
| Tiempo total generando los 48 casos | 16,55 s | 24,70 s |
| Duración total del audio resultante | 32,08 s | 49,84 s |
| Revisión de contenido y parecido | Pendiente | Pendiente |

No se reprodujo audio para esas mediciones: primer bloque disponible no es primer sonido acústico. La referencia importada tiene señal no nula y no presenta muestras saturadas en PCM16; esto no garantiza que su contenido sea adecuado o que el audio generado se entienda.

En el ensayo original, muchas frases terminaron a los 0,48 s. Es un indicio de terminación prematura, sin un diagnóstico auditivo aún. El [runtime original de Pocket TTS](https://github.com/kyutai-labs/pocket-tts/blob/main/pocket_tts/models/tts_model.py) ignora EOS durante los primeros seis frames para evitar que una voz termine antes de pronunciar una palabra corta. El wrapper ONNX fijado no contiene esa protección. La segunda variante aplica ese comportamiento mediante `eos_guard.py`, sin alterar los archivos del exportador ni los pesos. Registra los logits EOS originales y los frames en los que se suprimió la parada. El aumento de duración no demuestra corrección del mensaje.

Estos picos de memoria superan la RAM visible de la tablet registrada, aunque corresponden a un proceso Python/ONNX en otra arquitectura. Impiden declarar que la configuración actual sea apta para esa tablet; no son una medición ni una prueba de fallo de la inferencia Android.

La página local `revision-voz.html` permite escuchar cada ejecución, escribir lo entendido antes de abrir el texto esperado y guardar `revision-voz.json`. No envía datos a servidores. Todos los casos comienzan pendientes; no se aprueba automáticamente la integración.

Se comprobó con Playwright que la página muestra los filtros, carga el primer WAV sin error de medios y exporta 96 registros con todas las valoraciones pendientes. La descarga de prueba contiene una marca explícita de prueba de interfaz y se conserva aparte; no es una transcripción ni una evaluación humana. El navegador no registró errores de consola en esta verificación.

## Resultado de la revisión humana y diagnóstico posterior

Se recibió `revision-voz.json` del usuario. Se verificaron los 96 identificadores únicos y sus hashes contra los WAV. El original se conservó sin modificaciones, junto con su resumen, en `.artifacts/voice-lab/reviews/human-1793569805891019300/`. No se ejecuta texto procedente de las notas de la revisión.

La revisión cubre los 36 audios prioritarios (18 mensajes con dos semillas) de la variante INT8 con protección inicial. Cinco fueron marcados como correctos, 22 con cortes y nueve como ininteligibles. Los otros doce casos de esa variante y los 48 del exportador original siguen pendientes. El parecido se marcó como sí en nueve casos y no en nueve; los demás quedaron pendientes. El parecido no compensa un fallo de contenido. No se calcula un porcentaje de eficacia ni se generaliza a otros hablantes o frases.

El resultado rechaza esta configuración para integrarla: fallan «No», «Sí», «No quiero», «No quiero agua» y «Necesito ayuda», entre otros. Se conserva la categoría elegida por el revisor; por ejemplo, la transcripción «mi nombre» para el caso «Tengo hambre» se registra como fue recibida, marcada con cortes, sin reinterpretarla como una transcripción automática.

Se realizaron dos comparaciones breves nuevas con los mismos seis mensajes y las mismas dos semillas:

- **FP32:** tres archivos adicionales del mismo modelo/revisión, fijados en `model_manifest_fp32.json` y verificados por hash. Se mantuvieron muestra, temperatura 0,7, un paso LSD y protección inicial de seis frames. Los doce audios siguen terminando a los 0,88 s y registran EOS a partir del frame 6. El pico RSS muestreado fue 2.683.088.896 bytes. Quitar la cuantización no elimina este patrón de duración; la calidad auditiva de esta variante no fue calificada.
- **INT8 con pausa final de referencia:** el runtime original utiliza [end_on_pause](https://github.com/kyutai-labs/pocket-tts/blob/main/pocket_tts/data/audio_utils.py) para evitar que una referencia terminada en habla provoque una continuación o un inicio incorrecto. El wrapper fijado no lo hace. Se expresó ese tratamiento en NumPy: ventanas de 20 ms, piso relativo de 35 dB, fundido final de 20 ms y pausa de 80 ms. Son los parámetros del runtime consultado, no límites clínicos propuestos. El audio original no se modifica; el acondicionamiento temporal pasa de 360.000 a 361.440 muestras y registra su hash. Los doce audios también duran 0,88 s; pico RSS 2.432.167.936 bytes. Queda pendiente escuchar si cambia el ruido inicial o el contenido.

Las comparaciones se conservan por separado. No se afirma que hayan solucionado el problema. La página `revision-pausa.html` muestra solo los doce audios con pausa final y descarga `revision-pausa.json`, para evitar confundirlos con la revisión anterior. La prueba Android de generación permanece pendiente hasta disponer de una configuración que supere la evaluación de contenido.

## Segunda revisión humana: pausa final rechazada

Se recibió `revision-pausa.json` y se verificaron los doce identificadores y hashes contra los WAV de `host-1793570029067201000`. El archivo original, su resumen y la comparación por caso se conservan en `.artifacts/voice-lab/reviews/human-1793571476866727300/`.

El usuario marcó ocho casos como ininteligibles, tres con cortes y uno pendiente. No hay casos marcados correctos. En el caso pendiente de «Quiero agua» anotó esa frase como escuchada, pero se conserva pendiente tal como la evaluó: no se convierte en aprobado por comparar cadenas de texto. El parecido se marcó como sí en tres casos, no en ocho y quedó pendiente en uno.

La comparación se limita a los mismos doce pares mensaje/semilla de la primera tanda. Antes había cinco ininteligibles y siete con cortes; con pausa final hay ocho ininteligibles, tres con cortes y uno pendiente. Ninguna de esas dos tandas tiene un caso marcado como correcto en este subconjunto. No se acredita una mejora de contenido por el tratamiento de pausa. En «Necesito ayuda», el usuario anotó «necesito ir al» en una toma y «necesito» en otra, ambas marcadas con cortes; se conservan esas observaciones sin atribuirles una causa confirmada.

Como diagnóstico técnico se comprobó el avance de los contadores de las seis capas del LM: parten de cero, llegan a 189 tras las 189 posiciones de voz/BOS y a 194 después de cinco tokens de «No quiero agua». Las salidas ONNX incrementan los contadores mediante `Add`. Esta comprobación descarta un contador de prefijo detenido en ese recorrido; no acredita el resto del runtime ni identifica el origen del ruido o de la parada temprana. Se conserva en `.artifacts/voice-lab/diagnostics/state-counter-check.json`.

**Decisión:** no integrar ninguna de las dos variantes revisadas ni utilizarlas en el tablero infantil. La conclusión se limita a esta exportación, muestra y configuración. La causa raíz sigue abierta; el próximo diagnóstico debe contrastar una implementación de referencia del modelo y la exportación antes de pedir más revisiones humanas. Los cambios de pausa, por sí solos, ya no justifican nuevas tandas para el usuario.

## Uso de la captura

Compilar expresamente la variante del laboratorio:

```powershell
C:\flutter\bin\flutter.bat build apk --debug --no-pub --dart-define=VOICE_LAB_ENABLED=true
```

La entrada aparece en **Acceso de adulto → Preferencias → Prueba experimental de voz**. Si la instalación es nueva, crear primero el perfil y su PIN. El padre debe leer las condiciones, confirmar que la voz le pertenece y autorizar expresamente la grabación. El operador no debe aceptar esas condiciones por él. El permiso de Android también debe concederlo la persona que usa la tablet.

Leer el texto propuesto con voz habitual en un lugar tranquilo durante 10–15 segundos, sin música ni otra persona hablando. Se puede detener y guardar antes; la captura rechaza menos de tres segundos y se limita a quince. Salir o pasar la aplicación a segundo plano descarta la toma en curso. La muestra anterior se conserva hasta guardar correctamente una nueva toma. Escuchar y repetir si hay ruido, distorsión o palabras cortadas.

El WAV y `consent.json` se guardan bajo `files/voice_lab/<perfil>/` en el almacenamiento privado, excluidos del backup y de la transferencia automática del sistema. La autorización incluye texto, versión, fecha declarada, finalidad y SHA256 del WAV. Es un registro de consentimiento de esta prueba, no una verificación biométrica de identidad. El botón de borrado elimina la muestra del dispositivo; las copias exportadas y sus audios derivados deben borrarse también en la computadora si se retira la autorización.

No hace falta buscar una ruta privada de archivo en el teléfono. Si ADB está disponible, el operador puede copiar el par por USB al laboratorio local mediante el script descrito en [herramientas](../tool/voice_lab/README.md).

También se puede pulsar **Exportar muestra de prueba** y elegir **Descargas** en el selector de documentos. Se guarda un ZIP con `reference.wav` y `consent.json`, sin alterar los originales. Cancelar el selector conserva la muestra. La exportación está bloqueada durante una grabación o guardado y requiere que ya exista una muestra. El ZIP exportado queda en almacenamiento compartido; no está cubierto por la exclusión del backup privado. Copiarlo por USB a la computadora y borrarlo al retirar la autorización. La app no inicia ningún envío de la voz a un servicio externo; elegir almacenamiento local en el selector.

El guardado usa el [selector de documentos de Android](https://developer.android.com/training/data-storage/shared/documents-files) con `ACTION_CREATE_DOCUMENT`, sin pedir acceso general a los archivos. No requiere depuración USB.

## Modelo y correspondencia del runtime

Se fijó `KevinAHM/pocket-tts-onnx`, revisión `58a6d00cf13d239b6748cb0769f35c580a8f606c`, exportación `spanish` de seis capas e INT8. El manifiesto conserva nombres, tamaños, hashes y procedencia. Pesos y auxiliares suman 165.233.960 bytes; el wrapper se registra aparte. La atribución y las licencias declaradas por el exportador se indican en el [manifiesto](../tool/voice_lab/model_manifest.json) y deben acompañar una eventual distribución de esos archivos.

La carga en Python no acredita compatibilidad con `sherpa_onnx`. El wrapper seleccionado usa SentencePiece, `bundle.json`, un vector BOS y estados definidos en el manifiesto, algunos inicializados con NaN. El runtime Pocket examinado de sherpa inicializa estados de otra forma y utiliza archivos de tokenización distintos. Se debe resolver esa correspondencia y comparar resultados antes de usarlo en Android; renombrar los archivos no valida la conversión. Tampoco cuenta como inferencia Android reproducir un WAV generado en la computadora.

## Criterios de evaluación

1. **Contenido en español.** Generar los 24 mensajes del corpus con dos semillas. Escuchar primero sin consultar el texto y escribir lo entendido; comparar después con la frase esperada. Revisar especialmente «No», «No quiero», «No quiero agua», «No me duele», «Necesito ayuda», baño, dolor y parar. Toda negación omitida o invertida, necesidad cambiada, palabra añadida relevante o final cortado bloquea la integración. Registrar también si el padre reconoce un parecido aceptable; el parecido no sustituye la comprensión. Una muestra satisfactoria no demuestra comportamiento correcto para cualquier frase.
2. **Mismo modelo en ARM64.** Registrar revisión, hashes, runtime, hilos, semilla, condiciones de arranque frío/caliente y muestra utilizada. Medir desde la solicitud hasta el primer audio enviado al dispositivo de salida y, por separado, el inicio acústico cuando se disponga de instrumentación. Registrar pico PSS/RSS con intervalo de muestreo, tiempo de generación, cortes de reproducción, cancelación y estado térmico. La temperatura de batería se etiqueta como tal; no se presenta como temperatura de CPU. Repetir con frases cortas, largas y uso continuado; comprobar red desactivada después de preparar los archivos. No interpretar el muestreador externo como ejecución del modelo.
3. **Interfaz y cancelación.** Síntesis en un hilo/isolate independiente, tablero y botón Detener siempre operables. Al detener, vaciar reproducción e impedir que un resultado atrasado vuelva a sonar. Probar nueva frase durante generación, navegación, pantalla apagada, interrupción de audio y presión de memoria. Medir la latencia de detención; aún no hay un umbral aprobado ni un resultado real. El adulto debe poder deshabilitar y borrar la voz experimental; conservar una opción de comunicación disponible ante un fallo.

La generación en computadora y la primera revisión humana ya se ejecutaron; la variante revisada falló. Siguen pendientes la revisión de las variantes diagnósticas y el primer sonido, cortes, cancelación y temperatura durante inferencia Android. No se registran como cero ni como pruebas aprobadas.

## Fuentes del modelo

- [Exportación ONNX y wrapper](https://huggingface.co/KevinAHM/pocket-tts-onnx/tree/58a6d00cf13d239b6748cb0769f35c580a8f606c).
- [Proyecto Pocket TTS](https://github.com/kyutai-labs/pocket-tts).
- [Ruta Pocket de sherpa-onnx](https://k2-fsa.github.io/sherpa/onnx/tts/pocket.html).
