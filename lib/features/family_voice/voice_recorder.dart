import 'package:flutter/services.dart';

/// Graba una toma temporal. Solo existe una: empezar otra la sustituye.
abstract class VoiceRecorder {
  /// Pide permiso si hace falta y termina cuando ya se está grabando.
  Future<void> start();

  /// Devuelve la ruta de la toma.
  Future<String> stop();

  /// Detiene la grabación y borra la toma temporal.
  Future<void> cancel();
}

class NativeVoiceRecorder implements VoiceRecorder {
  const NativeVoiceRecorder();
  static const _channel = MethodChannel('tuki_tuki/family_voice');
  @override
  Future<void> start() => _channel.invokeMethod('start');
  @override
  Future<String> stop() async => (await _channel.invokeMethod<String>('stop'))!;
  @override
  Future<void> cancel() => _channel.invokeMethod('cancel');
}
