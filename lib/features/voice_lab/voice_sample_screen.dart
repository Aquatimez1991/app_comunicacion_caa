import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'voice_sample_service.dart';

class VoiceSampleScreen extends StatefulWidget {
  final int profileId;
  final VoiceSampleBackend? backend;
  const VoiceSampleScreen({super.key, required this.profileId, this.backend});
  @override
  State<VoiceSampleScreen> createState() => _VoiceSampleScreenState();
}

class _VoiceSampleScreenState extends State<VoiceSampleScreen>
    with WidgetsBindingObserver {
  late final VoiceSampleBackend _backend;
  VoiceSampleStatus _status = const VoiceSampleStatus();
  bool _isFather = false,
      _authorized = false,
      _busy = false,
      _polling = false,
      _playing = false;
  String? _message;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _backend = widget.backend ?? NativeVoiceSampleBackend();
    unawaited(_refresh());
    _timer = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => unawaited(_refresh()),
    );
  }

  Future<void> _refresh() async {
    if (_polling) return;
    _polling = true;
    try {
      final status = await _backend.status(widget.profileId);
      if (mounted) setState(() => _status = status);
    } catch (_) {
      if (mounted) {
        setState(
          () => _message =
              'No se pudo consultar la muestra. Esta captura requiere Android.',
        );
      }
    } finally {
      _polling = false;
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () => _message = error.message ?? 'No se pudo completar la captura.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _message =
              'No se pudo completar la captura. Puedes seguir usando el comunicador.',
        );
      }
    } finally {
      await _refresh();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _start() async {
    if (!_isFather || !_authorized) return;
    if (_status.hasSample) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Preparar otra muestra'),
          content: const Text(
            'La muestra anterior se sustituirá si la nueva grabación se guarda correctamente.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Conservar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Grabar otra'),
            ),
          ],
        ),
      );
      if (replace != true || !mounted) return;
    }
    await _run(() async {
      await _backend.stopPreview();
      await _backend.start(widget.profileId);
    });
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Borrar muestra y autorización'),
        content: const Text(
          'Se borrarán de este dispositivo. Si copiaste la muestra a la computadora, esa copia debe borrarse allí.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Conservar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _run(() async {
        await _backend.stopPreview();
        await _backend.delete(widget.profileId);
      });
      if (mounted) {
        setState(() {
          _authorized = false;
          _isFather = false;
        });
      }
    }
  }

  Future<void> _listen() async {
    final path = _status.path;
    if (path == null) return;
    setState(() => _playing = true);
    try {
      await _backend.preview(path);
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'No se pudo escuchar la grabación.');
      }
    } finally {
      if (mounted) setState(() => _playing = false);
    }
  }

  Future<void> _export() => _run(() async {
    await _backend.stopPreview();
    final saved = await _backend.export(widget.profileId);
    if (mounted) {
      setState(
        () => _message = saved
            ? 'Archivo exportado. Cópialo por USB a la computadora para evaluar la voz.'
            : 'Exportación cancelada. La grabación sigue guardada en la aplicación.',
      );
    }
  });

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refresh());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_backend.stopPreview());
      // Android cancela la captura al perder la actividad; no graba en segundo plano.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    unawaited(_backend.cancel(widget.profileId).catchError((Object _) {}));
    unawaited(_backend.stopPreview().catchError((Object _) {}));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = _busy || _status.recording || _status.finishing;
    return Scaffold(
      appBar: AppBar(title: const Text('Prueba de voz del padre')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Preparar una muestra adulta',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            const Text(
              'Esta etapa recoge una muestra para evaluar el español y la inteligibilidad. Todavía no activa una voz clonada en el comunicador.',
            ),
            const SizedBox(height: 16),
            Text(
              'Condiciones de la prueba',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(voiceTerms),
            CheckboxListTile(
              key: const ValueKey('father-adult'),
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Soy el padre adulto titular de la voz que se grabará.',
              ),
              value: _isFather,
              onChanged: active
                  ? null
                  : (v) => setState(() => _isFather = v == true),
            ),
            CheckboxListTile(
              key: const ValueKey('voice-authorized'),
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'He leído las condiciones y autorizo expresamente esta grabación y su evaluación local.',
              ),
              value: _authorized,
              onChanged: active
                  ? null
                  : (v) => setState(() => _authorized = v == true),
            ),
            const Divider(height: 24),
            const Text(
              'En un lugar tranquilo, lee con tu voz habitual durante 10–15 segundos. Al salir durante una grabación se descarta la toma en curso.',
            ),
            const SizedBox(height: 8),
            const SelectableText(
              '«Hola, esta es mi voz. Quiero que el comunicador ayude a mi hijo a pedir agua, decir que no, solicitar ayuda y expresar lo que necesita.»',
            ),
            const SizedBox(height: 16),
            if (_status.recording)
              Text(
                'Grabando: ${(_status.elapsedMs / 1000).floor()} de 15 segundos',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            if (_status.finishing)
              const Text('Guardando la muestra y su autorización…'),
            if (_status.hasSample && !active)
              const Text(
                'Hay una muestra guardada localmente para este perfil.',
              ),
            if (_status.error != null || _message != null)
              Semantics(
                liveRegion: true,
                child: Text(_status.error ?? _message!),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  key: const ValueKey('record-voice'),
                  onPressed: _isFather && _authorized && !active
                      ? _start
                      : null,
                  icon: const Icon(Icons.mic_none),
                  label: const Text('Grabar muestra'),
                ),
                if (_status.recording)
                  FilledButton.tonal(
                    onPressed: () =>
                        _run(() => _backend.stop(widget.profileId)),
                    child: const Text('Detener y guardar'),
                  ),
                if (_status.recording)
                  TextButton(
                    onPressed: () =>
                        _run(() => _backend.cancel(widget.profileId)),
                    child: const Text('Descartar toma'),
                  ),
                if (_status.hasSample && !active && !_playing)
                  OutlinedButton(
                    onPressed: _listen,
                    child: const Text('Escuchar grabación'),
                  ),
                if (_status.hasSample && !active)
                  OutlinedButton.icon(
                    key: const ValueKey('export-voice'),
                    onPressed: _export,
                    icon: const Icon(Icons.save_alt),
                    label: const Text('Exportar muestra de prueba'),
                  ),
                if (_playing)
                  OutlinedButton(
                    onPressed: () async {
                      await _backend.stopPreview();
                      if (mounted) setState(() => _playing = false);
                    },
                    child: const Text('Detener escucha'),
                  ),
                if (_status.hasSample && !active)
                  TextButton(
                    onPressed: _delete,
                    child: const Text('Borrar muestra y autorización'),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Para continuar sin depuración USB, pulsa «Exportar muestra de prueba» y guarda el ZIP en Descargas del dispositivo. Incluye la grabación y su autorización. Después cópialo por cable a la computadora. Esta copia queda fuera del almacenamiento privado: bórrala también si retiras la autorización.',
            ),
          ],
        ),
      ),
    );
  }
}
