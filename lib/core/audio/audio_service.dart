import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../../shared/models/family_voice.dart';
import '../database/models/perfil_nino.dart';

enum PlaybackStatus { idle, playing, error }

/// Parte de un mensaje. Con [recording] suena esa voz; si no, se sintetiza.
typedef Utterance = ({String text, String? recording});

abstract class SpeechBackend {
  Future<void> get ready;
  Future<void> stop();
  Future<void> configure({
    required double pitch,
    String? name,
    String? locale,
    double volume = 1,
    double rate = .5,
  });
  Future<void> speak(String text);

  /// Termina al acabar el archivo o al detenerlo.
  Future<void> playFile(String path);
  Future<List<Map<String, String>>> voices();
}

class _NativeSpeechBackend implements SpeechBackend {
  final _tts = FlutterTts();
  final _player = AudioPlayer();
  late final Future<void> _ready = _initialize();
  Future<void> _initialize() async {
    // Los archivos son locales y breves: no esperar 30 s a uno dañado.
    AudioPlayer.preparationTimeout = const Duration(seconds: 5);
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1);
    await _tts.awaitSpeakCompletion(true);
  }

  @override
  Future<void> get ready => _ready;
  @override
  Future<void> stop() async {
    await Future.wait([_tts.stop(), _player.stop()]);
  }

  @override
  Future<void> configure({
    required double pitch,
    String? name,
    String? locale,
    double volume = 1,
    double rate = .5,
  }) async {
    // Antes que la voz sintética: las grabaciones no dependen de ella.
    await _player.setVolume(volume);
    final language = await _tts.setLanguage(locale ?? 'es-ES');
    if (language != 1) throw StateError('Idioma de voz no disponible');
    await _tts.setPitch(pitch);
    await _tts.setVolume(volume);
    await _tts.setSpeechRate(rate);
    if (name != null && locale != null) {
      final voice = await _tts.setVoice({'name': name, 'locale': locale});
      if (voice != 1) throw StateError('Voz seleccionada no disponible');
    }
  }

  @override
  Future<void> speak(String text) async {
    final result = await _tts.speak(text);
    if (result != 1) throw StateError('Motor de voz no disponible');
  }

  @override
  Future<void> playFile(String path) async {
    final finished = _player.onPlayerStateChanged.firstWhere(
      (s) => s == PlayerState.completed || s == PlayerState.stopped,
    );
    await _player.play(DeviceFileSource(path));
    // Un archivo que se corta no debe dejar el resto del mensaje sin decir.
    await finished.timeout(maxFamilyVoice + const Duration(seconds: 5));
  }

  @override
  Future<List<Map<String, String>>> voices() async {
    await ready;
    final result = await _tts.getVoices;
    if (result is! List) return [];
    return result
        .whereType<Map>()
        .where((v) => v['locale'].toString().toLowerCase().startsWith('es'))
        .map(
          (v) => {
            'name': v['name'].toString(),
            'locale': v['locale'].toString(),
          },
        )
        .toList();
  }
}

/// Serializa inicio/detención e invalida solicitudes de un contexto anterior.
class AudioService extends ChangeNotifier {
  static final _instance = AudioService._(_NativeSpeechBackend());
  factory AudioService() => _instance;
  AudioService._(this._backend) : _configured = false;
  @visibleForTesting
  AudioService.testing(SpeechBackend backend)
    : _backend = backend,
      _configured = true;

  final SpeechBackend _backend;
  Future<void> _commands = Future.value();
  int _generation = 0;
  bool _disposed = false;
  bool _configured;
  PlaybackStatus _status = PlaybackStatus.idle;
  PlaybackStatus get status => _status;
  String? error;

  Future<void> _enqueue(Future<void> Function() action) {
    final result = _commands.then((_) => action());
    _commands = result.catchError((Object _) {});
    return result;
  }

  void _update(PlaybackStatus value, [String? message]) {
    if (_disposed) return;
    _status = value;
    error = message;
    notifyListeners();
  }

  Future<void> setConfig(
    PerfilNino perfil, {
    String? voiceName,
    String? voiceLocale,
    bool preserveLegacyPitch = true,
    double volume = 1,
    double rate = .5,
  }) async {
    ++_generation;
    _configured = false;
    await _enqueue(() async {
      try {
        await _backend.ready;
        await _backend.stop();
        await _backend.configure(
          pitch: voiceName == null && preserveLegacyPitch
              ? (perfil.vozFemenina ? 1.2 : 0.7)
              : 1,
          name: voiceName,
          locale: voiceLocale,
          volume: volume,
          rate: rate,
        );
        _configured = true;
        _update(PlaybackStatus.idle);
      } catch (_) {
        _configured = false;
        _update(
          PlaybackStatus.error,
          'La voz no está disponible. El mensaje sigue visible.',
        );
      }
    });
  }

  Future<List<Map<String, String>>> availableVoices() => _backend.voices();

  /// Reproduce la grabación de [path] si existe; si no, dice [textoTTS].
  Future<void> playAudioFisico(String path, {String? textoTTS}) =>
      _speak([(text: textoTTS ?? '', recording: path.isEmpty ? null : path)]);
  Future<void> reproducirOracion(List<Utterance> partes) async {
    if (partes.isNotEmpty) await _speak(partes);
  }

  /// Une las palabras sintetizadas seguidas para conservar su entonación.
  static List<Utterance> _merge(List<Utterance> parts) {
    final result = <Utterance>[];
    for (final part in parts) {
      if (part.recording == null &&
          result.isNotEmpty &&
          result.last.recording == null) {
        final previous = result.removeLast();
        result.add((text: '${previous.text} ${part.text}', recording: null));
      } else {
        result.add(part);
      }
    }
    return result;
  }

  Future<void> _playAll(List<Utterance> parts, int token) async {
    for (final part in parts) {
      if (token != _generation) return;
      if (part.recording case final recording?) {
        try {
          await _backend.playFile(recording);
          continue;
        } catch (_) {
          if (token != _generation) return;
          // Omitir una palabra cambiaría el mensaje: se dice con la otra voz.
          if (!_configured || part.text.isEmpty) rethrow;
        }
      }
      await _backend.speak(part.text);
    }
  }

  Future<void> _speak(List<Utterance> message) async {
    final parts = _merge(message);
    final synthesized = parts.any((p) => p.recording == null);
    final token = ++_generation;
    await _enqueue(() async {
      try {
        if (synthesized) {
          await _backend.ready;
          if (!_configured) throw StateError('Configura una voz disponible');
        }
        if (token != _generation) return;
        await _backend.stop();
        if (token != _generation) return;
        _update(PlaybackStatus.playing);
        // La cola queda disponible para interrumpir durante la locución.
        unawaited(
          _playAll(parts, token)
              .then((_) {
                if (token == _generation) _update(PlaybackStatus.idle);
              })
              .catchError((Object _) {
                if (token == _generation) {
                  _update(
                    PlaybackStatus.error,
                    'No se pudo reproducir. El mensaje sigue visible.',
                  );
                }
              }),
        );
      } catch (_) {
        if (token == _generation) {
          _update(
            PlaybackStatus.error,
            'La voz no está disponible. El mensaje sigue visible.',
          );
        }
      }
    });
  }

  Future<void> detenerOracion() async {
    ++_generation;
    await _enqueue(() async {
      try {
        await _backend.ready;
        await _backend.stop();
        _update(PlaybackStatus.idle);
      } catch (_) {
        _update(PlaybackStatus.error, 'No se pudo acceder al motor de voz.');
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    super.dispose();
  }
}
