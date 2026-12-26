import 'dart:async';
import 'package:app_comunicacion_caa/core/audio/audio_service.dart';
import 'package:app_comunicacion_caa/core/database/isar_repository.dart';
import 'package:app_comunicacion_caa/core/database/models/perfil_nino.dart';
import 'package:app_comunicacion_caa/core/security/security_service.dart';
import 'package:app_comunicacion_caa/shared/models/pictograma.dart';
import 'package:app_comunicacion_caa/shared/models/tablero.dart';

class FakeSpeech extends SpeechBackend {
  final List<String> spoken = [];
  final List<Completer<void>> completions = [];
  final Completer<void>? initialization;
  int stops = 0;
  final List<(double, double)> configurations = [];
  bool rejectConfiguration = false;
  FakeSpeech({this.initialization});
  @override
  Future<void> get ready => initialization?.future ?? Future.value();
  @override
  Future<void> configure({
    required double pitch,
    String? name,
    String? locale,
    double volume = 1,
    double rate = .5,
  }) async {
    if (rejectConfiguration) throw StateError('Idioma no disponible');
    configurations.add((volume, rate));
  }

  @override
  Future<void> stop() async {
    stops++;
  }

  @override
  Future<void> speak(String text) => _utter(text);

  final Set<String> brokenFiles = {};
  @override
  Future<void> playFile(String path) => brokenFiles.contains(path)
      ? Future.error(StateError('Archivo dañado'))
      : _utter('▶ $path');

  Future<void> _utter(String entry) {
    spoken.add(entry);
    final completion = Completer<void>();
    completions.add(completion);
    return completion.future;
  }

  @override
  Future<List<Map<String, String>>> voices() async => [];
}

class FakeRepository extends IsarRepository {
  final Map<int, Tablero> boards;
  final Map<int, List<Pictograma>> pictures;
  final List<PerfilNino> profiles;
  FakeRepository(this.boards, this.pictures, this.profiles);
  @override
  Future<Tablero?> obtenerTablero(int id) async => boards[id];
  @override
  Future<List<Tablero>> obtenerTablerosDelPerfil(PerfilNino perfil) async =>
      boards.values.toList();
  @override
  Future<List<Pictograma>> obtenerPictogramasPorTablero(int idTablero) async =>
      List.of(pictures[idTablero] ?? []);
  @override
  Future<List<PerfilNino>> obtenerPerfiles() async => profiles;
  @override
  Future<void> migrarDatosAntiguos() async {}
}

class FakeSecurity extends SecurityService {
  @override
  Future<bool> isPinConfigured() async => true;
  @override
  Future<bool> verifyPin(String inputPin) async => inputPin == '4826';
}

Pictograma picture(
  int id,
  String text, {
  String color = '#FFFFFF',
  String path = '',
}) => Pictograma()
  ..id = id
  ..texto = text
  ..colorFondoHex = color
  ..rutaImagenLocal = path
  ..rutaAudioLocal = ''
  ..posicionIndice = id;

PerfilNino sampleProfile() => PerfilNino()
  ..id = 1
  ..nombre = 'Perfil de prueba'
  ..tableroPrincipalId = 10;
