import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/audio/audio_service.dart';
import '../../shared/models/family_voice.dart';
import 'voice_recorder.dart';

enum _Step { idle, busy, recording }

/// Graba, escucha o retira la voz familiar de un pictograma.
/// Devuelve `true` si se guardó un cambio.
class FamilyVoiceDialog extends StatefulWidget {
  final String text;

  /// Grabación actual, o nulo si suena la voz del dispositivo.
  final String? current;

  /// Recibe la toma temporal, o nulo para volver a la voz del dispositivo.
  final Future<void> Function(String? take) onSave;
  final VoiceRecorder recorder;
  final AudioService audio;
  FamilyVoiceDialog({
    super.key,
    required this.text,
    required this.current,
    required this.onSave,
    this.recorder = const NativeVoiceRecorder(),
    AudioService? audio,
  }) : audio = audio ?? AudioService();
  @override
  State<FamilyVoiceDialog> createState() => _FamilyVoiceDialogState();
}

class _FamilyVoiceDialogState extends State<FamilyVoiceDialog>
    with WidgetsBindingObserver {
  _Step _step = _Step.idle;
  String? _take, _message;
  bool _remove = false, _listened = false;
  int _seconds = 0;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    unawaited(widget.audio.detenerOracion());
    // La toma guardada ya se copió; la temporal nunca debe quedar atrás.
    unawaited(widget.recorder.cancel().catchError((Object _) {}));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed || _step != _Step.recording) return;
    _clock?.cancel();
    unawaited(widget.recorder.cancel().catchError((Object _) {}));
    setState(() {
      _step = _Step.idle;
      _message = 'La grabación se interrumpió. Vuelve a intentarlo.';
    });
  }

  Future<void> _run(Future<_Step> Function() action) async {
    setState(() {
      _step = _Step.busy;
      _message = null;
      _listened = false;
    });
    var next = _Step.idle;
    String? message;
    try {
      next = await action();
    } on PlatformException catch (error) {
      message = error.message;
    } on MissingPluginException {
      message = 'Este dispositivo no permite grabar desde la aplicación.';
    } catch (_) {
      message = 'No se pudo completar. Vuelve a intentarlo.';
    }
    if (!mounted) return;
    setState(() {
      _step = next;
      _message = message;
    });
  }

  Future<void> _start() => _run(() async {
    // Sin esperar, el micrófono recogería la voz que esté sonando.
    await widget.audio.detenerOracion();
    if (!mounted) return _Step.idle;
    _take = null;
    _remove = false;
    await widget.recorder.start();
    if (!mounted) return _Step.idle;
    _seconds = 0;
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _seconds++);
      if (_seconds >= maxFamilyVoice.inSeconds) _stop();
    });
    return _Step.recording;
  });

  Future<void> _stop() {
    _clock?.cancel();
    return _run(() async {
      _take = await widget.recorder.stop();
      return _Step.idle;
    });
  }

  Future<void> _listen(String path) async {
    setState(() => _listened = true);
    // Sin texto alternativo: aquí importa oír la grabación o saber que falla.
    await widget.audio.playAudioFisico(path);
  }

  Future<void> _save() => _run(() async {
    await widget.audio.detenerOracion();
    await widget.onSave(_take);
    if (mounted) Navigator.pop(context, true);
    return _Step.busy;
  });

  String get _status {
    if (_step == _Step.recording) {
      return 'Grabando: $_seconds de ${maxFamilyVoice.inSeconds} segundos';
    }
    if (_remove) {
      return 'Al guardar se borrará la grabación y sonará la voz del dispositivo.';
    }
    if (_take != null) {
      return widget.current == null
          ? 'Grabación lista. Escúchala antes de guardarla.'
          : 'Grabación lista. Al guardar sustituirá a la anterior.';
    }
    return widget.current == null
        ? 'Ahora suena la voz del dispositivo.'
        : 'Ahora suena una voz grabada.';
  }

  @override
  Widget build(BuildContext context) {
    final idle = _step == _Step.idle;
    final playable = _remove ? null : _take ?? widget.current;
    return PopScope(
      canPop: _step != _Step.busy,
      child: AlertDialog(
        scrollable: true,
        title: Text('Voz de «${widget.text}»'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_status, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                if (_step == _Step.recording)
                  FilledButton.icon(
                    onPressed: _stop,
                    icon: const Icon(Icons.stop),
                    label: const Text('Terminar'),
                  )
                else
                  FilledButton.tonalIcon(
                    onPressed: idle ? _start : null,
                    icon: const Icon(Icons.mic_none),
                    label: Text(playable == null ? 'Grabar' : 'Grabar otra'),
                  ),
                if (playable != null && _step != _Step.recording)
                  OutlinedButton.icon(
                    onPressed: idle ? () => _listen(playable) : null,
                    icon: const Icon(Icons.volume_up_outlined),
                    label: const Text('Escuchar'),
                  ),
                if (widget.current != null && _take == null && !_remove)
                  TextButton(
                    onPressed: idle
                        ? () => setState(() => _remove = true)
                        : null,
                    child: const Text('Usar la voz del dispositivo'),
                  ),
              ],
            ),
            ListenableBuilder(
              listenable: widget.audio,
              builder: (_, _) {
                final message =
                    _message ??
                    (_listened && widget.audio.status == PlaybackStatus.error
                        ? 'No se pudo reproducir la grabación.'
                        : null);
                return message == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(message),
                        ),
                      );
              },
            ),
            const SizedBox(height: 16),
            const Text(
              'Habla justo después de pulsar Grabar. Graba solo a quien esté de acuerdo; '
              'si es siempre la misma persona, el tablero suena igual en todas las palabras. '
              'La voz se queda en este dispositivo y en las copias que guardes.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _step == _Step.busy
                ? null
                : () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: idle && (_take != null || _remove) ? _save : null,
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}
