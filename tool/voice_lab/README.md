# Laboratorio local de voz

Preparación y límites: [experimento de voz adulta](../../docs/10_experimento_clonacion_voz.md). Estos scripts son herramientas de desarrollo y no forman parte del backend de voz Flutter.

Requiere Python 3.13 en el entorno usado para generar `requirements.lock`, `uv` y ADB para las operaciones USB. Todo el entorno, los pesos y los datos personales quedan en `.artifacts/voice-lab`, excluido de Git. No ejecutar `git add -f` sobre ese directorio. El intérprete global no se modifica.

```powershell
uv venv .artifacts/voice-lab/venv --python 3.13
uv pip sync tool/voice_lab/requirements.lock --python .artifacts/voice-lab/venv/Scripts/python.exe --require-hashes
$labPython = '.artifacts/voice-lab/venv/Scripts/python.exe'
& $labPython tool/voice_lab/prepare_models.py
& $labPython tool/voice_lab/prepare_models.py --verify-only
& $labPython -m unittest discover -s tool/voice_lab -p test_voice_lab.py -v
& $labPython tool/voice_lab/voice_lab.py inspect
```

`prepare_models.py` descarga archivos públicos del exportador a una revisión fija; comprueba tamaño y SHA256. No recibe voces ni acepta términos de modelos restringidos. `inspect` carga cinco sesiones y tokeniza el corpus, sin sintetizar voz. El manifiesto identifica al exportador KevinAHM y al proyecto de origen Kyutai/Pocket TTS; declara CC BY 4.0 para los pesos y Apache 2.0 para el código según el autor. No se incluyen esos pesos ni el wrapper externo en Git. Revisar y adjuntar sus licencias y atribuciones antes de redistribuirlos.

Después de que el padre haya guardado su muestra mediante la pantalla adulta, determinar su perfil por el directorio de captura, sin inspeccionar otros datos de la aplicación:

```powershell
$adbPath = "$env:LOCALAPPDATA\Android\sdk\platform-tools\adb.exe"
& $adbPath devices -l
# Sustituir SERIAL por el identificador del equipo físico autorizado.
& $adbPath -s SERIAL shell run-as com.caa.app_comunicacion_caa ls files/voice_lab
# Sustituir 1 por el identificador real del perfil de la muestra.
& $labPython tool/voice_lab/import_android_sample.py --serial SERIAL --profile-id 1
```

El importador copia `consent.json` y `reference.wav` a un directorio local único; verifica autorización, condiciones, hash y formato. Su salida indica la ruta local que debe utilizarse en el paso siguiente. `run-as` requiere esta instalación debug; no se obtienen datos de otras aplicaciones.

Si ADB falla, actualizar el APK sobre la instalación existente, sin desinstalar ni borrar sus datos. En la pantalla adulta de la muestra, pulsar **Exportar muestra de prueba**, elegir **Descargas** y guardar el ZIP. Copiarlo por cable mediante la transferencia normal de archivos a la computadora. No hace falta volver a grabar si la muestra ya está guardada.

```powershell
& $labPython tool/voice_lab/import_exported_sample.py RUTA_DEL_ZIP_COPIADO
```

El importador ZIP acepta únicamente el par esperado y rechaza otras rutas, archivos adicionales, tamaños inesperados y muestras que no coincidan con su autorización. No ejecuta el contenido del ZIP ni usa servicios externos. Si falla la validación, no conserva una muestra importada. El archivo ZIP original permanece donde lo haya guardado el operador.

```powershell
& $labPython tool/voice_lab/voice_lab.py evaluate --sample-dir RUTA_LOCAL_DE_LA_MUESTRA --repeats 2
```

Si se compara la protección contra terminación prematura del inicio, conservar el ensayo original y ejecutar otra variante explícita:

```powershell
& $labPython tool/voice_lab/voice_lab.py evaluate --sample-dir RUTA_LOCAL_DE_LA_MUESTRA --repeats 2 --minimum-eos-frames 6
& $labPython -m unittest discover -s tool/voice_lab -p 'test_*.py' -v
& $labPython tool/voice_lab/build_review_page.py RUTA_DEL_ENSAYO_ORIGINAL RUTA_DEL_ENSAYO_CON_PROTECCION
```

La protección solo suprime EOS en los primeros seis frames de cada fragmento; conserva los logits originales en `eos_trace` y no cambia pesos ni el wrapper fijado. No convierte un audio largo en un resultado aprobado. `runtime_variant` identifica la adaptación en el informe. La página generada `.artifacts/voice-lab/revision-voz.html` se abre en el navegador local, reproduce los WAV relativos y descarga un JSON de revisión. Guardar la revisión antes de cerrar; no se envía por red ni se conserva automáticamente entre aperturas.

Importar una revisión del usuario conserva el original y verifica los identificadores y el hash real de cada WAV. Los casos pendientes no cuentan como aprobados. Un parecido marcado como sí tampoco aprueba el contenido, y ningún valor de `integration_approved` procedente del archivo habilita la integración:

```powershell
& $labPython tool/voice_lab/import_human_review.py RUTA_DEL_JSON_DE_REVISION
```

Para una comparación controlada sin cuantizar se verifican los tres archivos adicionales del mismo modelo y revisión:

```powershell
& $labPython tool/voice_lab/prepare_models.py --manifest tool/voice_lab/model_manifest_fp32.json
& $labPython tool/voice_lab/voice_lab.py evaluate --sample-dir RUTA_LOCAL_DE_LA_MUESTRA --repeats 2 --minimum-eos-frames 6 --precision fp32 --case-id negacion_no --case-id afirmacion_si --case-id rechazo --case-id rechazo_agua --case-id agua --case-id ayuda
```

`--normalize-prompt-end` aplica por separado el tratamiento de pausa final de referencia del runtime original, sin alterar el WAV autorizado: recorta silencio final sobrante, funde los últimos 20 ms y añade 80 ms de pausa. Se registra la transformación en `reference_preprocessing`. Mantener cada comparación en su propio ensayo; no cambiar precisión, referencia y parámetros a la vez si se quiere aislar una causa.

El generador de páginas admite `--output .artifacts/voice-lab/revision-pausa.html` y filtros `--case-id`. La descarga toma el nombre de la página, en este ejemplo `revision-pausa.json`. Las ejecuciones disponibles se obtienen del informe; no hay un selector fijo que oculte variantes nuevas.

La generación se ejecuta en la computadora con los archivos previamente verificados y modo offline del cliente Hugging Face. Produce audios, `results.json` y `human_review.csv` bajo `.artifacts/voice-lab/runs`. La hoja queda sin calificar para revisión humana. No reproduce audio ni concluye que la voz es inteligible. `first_chunk_ready_ms` mide disponibilidad de un bloque generado, no primer sonido acústico. `host_process_rss_peak_sampled_bytes` es una máxima muestreada del proceso de la computadora, no memoria Android.

El muestreador externo se puede utilizar cuando exista una prueba real de inferencia ARM64:

```powershell
& $labPython tool/voice_lab/collect_android_metrics.py --serial SERIAL --run-id IDENTIFICADOR_DEL_ENSAYO --duration 60
```

Este comando no ejecuta el modelo. Captura PSS de la app, temperatura de batería e información térmica disponible del sistema. Primer sonido y cortes permanecen sin valor; `inference_run_verified` queda en falso. Una ejecución con la pantalla de captura o la app en reposo sirve únicamente de referencia para ese estado, nunca de benchmark del modelo. Los subprocesos ADB tienen timeout; mantener el equipo conectado y registrar interrupciones.

Al retirar el consentimiento, borrar también muestras exportadas, audios generados y resultados que contengan datos de voz. El botón de la tablet no puede borrar las copias de la computadora.
