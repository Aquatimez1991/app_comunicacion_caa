import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

const voiceLabEnabled = bool.fromEnvironment('VOICE_LAB_ENABLED');
const voiceTermsVersion = '1';
const voiceTerms =
    'Esta prueba utiliza una grabación de mi voz adulta para evaluar una voz sintética '
    'en español destinada al comunicador. Autorizo expresamente su grabación y su '
    'procesamiento local para esta evaluación. La muestra y el registro de esta '
    'autorización se guardarán en el almacenamiento privado de la aplicación, '
    'excluidos de sus copias de seguridad automáticas. Para evaluar el modelo en '
    'una computadora se podrán copiar por USB al laboratorio local. La prueba no '
    'sube mi voz a servicios de terceros. Puedo borrar la muestra desde este apartado; '
    'las copias que yo haya exportado deberán borrarse también en su destino. '
    'Todavía no se ha validado el parecido ni la inteligibilidad de la voz clonada '
    'y no se activará en el tablero infantil durante esta captura.';

class VoiceSampleStatus {
  final bool recording, finishing, hasSample;
  final int elapsedMs;
  final String? error, path;
  const VoiceSampleStatus({
    this.recording = false,
    this.finishing = false,
    this.hasSample = false,
    this.elapsedMs = 0,
    this.error,
    this.path,
  });
  factory VoiceSampleStatus.fromMap(Map<Object?, Object?> map) =>
      VoiceSampleStatus(
        recording: map['recording'] == true,
        finishing: map['finishing'] == true,
        hasSample: map['hasSample'] == true,
        elapsedMs: (map['elapsedMs'] as num?)?.toInt() ?? 0,
        error: map['error'] as String?,
        path: map['path'] as String?,
      );
}

abstract class VoiceSampleBackend {
  Future<VoiceSampleStatus> status(int profileId);
  Future<void> start(int profileId);
  Future<void> stop(int profileId);
  Future<void> cancel(int profileId);
  Future<void> delete(int profileId);
  Future<bool> export(int profileId);
  Future<void> preview(String path);
  Future<void> stopPreview();
}

class NativeVoiceSampleBackend implements VoiceSampleBackend {
  static const channel = MethodChannel('tuki_tuki/voice_lab');
  AudioPlayer? _player;
  Completer<void>? _previewDone;
  @override
  Future<VoiceSampleStatus> status(int profileId) async =>
      VoiceSampleStatus.fromMap(
        await channel.invokeMapMethod<Object?, Object?>('status', {
              'profileId': profileId,
            }) ??
            {},
      );
  @override
  Future<void> start(int profileId) => channel.invokeMethod('start', {
    'profileId': profileId,
    'adultAuthorized': true,
    'termsVersion': voiceTermsVersion,
    'termsText': voiceTerms,
    'acceptedAtMs': DateTime.now().millisecondsSinceEpoch,
  });
  @override
  Future<void> stop(int profileId) =>
      channel.invokeMethod('stop', {'profileId': profileId});
  @override
  Future<void> cancel(int profileId) =>
      channel.invokeMethod('cancel', {'profileId': profileId});
  @override
  Future<void> delete(int profileId) =>
      channel.invokeMethod('delete', {'profileId': profileId});
  @override
  Future<bool> export(int profileId) async =>
      await channel.invokeMethod<bool>('export', {'profileId': profileId}) ??
      false;
  @override
  Future<void> preview(String path) async {
    final player = _player = AudioPlayer();
    final done = _previewDone = Completer<void>();
    final subscription = player.onPlayerComplete.listen((_) {
      if (!done.isCompleted) done.complete();
    });
    try {
      await player.play(DeviceFileSource(path));
      await done.future;
    } finally {
      if (identical(_player, player)) _player = null;
      if (identical(_previewDone, done)) _previewDone = null;
      await subscription.cancel();
      await player.dispose();
    }
  }

  @override
  Future<void> stopPreview() async {
    final player = _player;
    _player = null;
    if (player != null) await player.stop();
    final done = _previewDone;
    if (done != null && !done.isCompleted) done.complete();
  }
}
