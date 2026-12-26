import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../core/audio/audio_service.dart';
import '../../../../core/database/isar_repository.dart';
import '../../../../core/database/models/perfil_nino.dart';
import '../../../../core/preferences/profile_settings.dart';
import '../../../../core/preferences/profile_settings_store.dart';
import '../../../../shared/models/family_voice.dart';
import '../../../../shared/models/pictograma.dart';
import '../../../../shared/models/tablero.dart';
import 'board_order.dart';
import 'comunicador_state.dart';

class ComunicadorController extends ChangeNotifier {
  final IsarRepository repository;
  final PerfilNino profile;
  final ProfileSettingsStore settingsStore;
  final AudioService audio;
  ComunicadorController({
    required this.repository,
    required this.profile,
    ProfileSettingsStore? settingsStore,
    AudioService? audio,
  }) : settingsStore = settingsStore ?? ProfileSettingsStore.instance,
       audio = audio ?? AudioService();

  ProfileSettings _settings = const ProfileSettings();
  Tablero? _board;
  List<Pictograma?> _slots = [];
  final List<Pictograma> _phrase = [];
  final Map<String, Pictograma> _known = {};
  List<Pictograma> _words = const [];
  List<Pictograma>? _undo;
  final List<int> _history = [];
  Set<int> _allowed = {};
  bool _loading = true, _resting = false, _disposed = false;
  int _request = 0;
  String? _error, _quickMessage;

  ComunicadorState get state => ComunicadorState(
    board: _board,
    slots: List.unmodifiable(_slots),
    phrase: List.unmodifiable(_phrase),
    settings: _settings,
    loading: _loading,
    resting: _resting,
    canUndo: _undo != null,
    canGoBack: _history.length > 1,
    error: _error,
    quickMessage: _quickMessage,
  );
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  /// Palabras de todos sus tableros. La lista es otra cada vez que se recargan.
  List<Pictograma> get words => _words;

  Pictograma? knownSupport(String text) => _known[text.toLowerCase()];

  Future<void> initialize({bool keepBoard = false}) async {
    final token = ++_request;
    _loading = true;
    _error = null;
    _emit();
    try {
      final settings = await settingsStore.load(profile.id);
      final boards = await repository.obtenerTablerosDelPerfil(profile);
      if (_disposed || token != _request) return;
      _settings = settings;
      _allowed = boards.map((b) => b.id).toSet();
      _known.clear();
      final current = <int, Pictograma>{};
      for (final board in boards) {
        final words = await repository.obtenerPictogramasPorTablero(board.id);
        if (_disposed || token != _request) return;
        for (final word in words) {
          if (word.abreTableroDestino.value == null) {
            _known.putIfAbsent(word.texto.toLowerCase(), () => word);
            current[word.id] = word;
          }
        }
      }
      _words = List.unmodifiable(current.values);
      // Un adulto pudo cambiar la foto o la voz de una palabra ya elegida.
      Pictograma refresh(Pictograma p) => current[p.id] ?? p;
      _phrase.setAll(0, _phrase.map(refresh).toList());
      _undo = _undo?.map(refresh).toList();
      unawaited(
        audio.setConfig(
          profile,
          voiceName: settings.voiceName,
          voiceLocale: settings.voiceLocale,
          preserveLegacyPitch: settings.legacyVoice,
          volume: settings.voiceVolume,
          rate: settings.speechRate,
        ),
      );
      final preserving = keepBoard && _allowed.contains(_board?.id);
      final id = preserving ? _board!.id : profile.tableroPrincipalId;
      if (!preserving) _history.clear();
      await _load(id, reset: !preserving);
    } catch (_) {
      if (!_disposed && token == _request) {
        _loading = false;
        _error =
            'No se pudo abrir este perfil. Reintenta o pide ayuda a un adulto.';
        _emit();
      }
    }
  }

  Future<void> _load(int id, {bool reset = false, bool back = false}) async {
    final token = ++_request;
    _loading = true;
    _error = null;
    _emit();
    try {
      if (!_allowed.contains(id)) throw StateError('Tablero fuera del perfil');
      final board = await repository.obtenerTablero(id);
      if (board == null) throw StateError('Tablero ausente');
      final pictures = await repository.obtenerPictogramasPorTablero(id);
      if (_disposed || token != _request) return;
      final order = preserveBoardOrder(
        pictures,
        _settings.boardOrders[id],
        legacy: _settings.legacyLayout,
      );
      final settings = _settings.copyWith(
        boardOrders: {..._settings.boardOrders, id: order},
      );
      await settingsStore.save(profile.id, settings);
      if (_disposed || token != _request) return;
      _settings = settings;
      final byId = {for (final pic in pictures) pic.id: pic};
      _slots = order.map((id) => byId[id]).toList();
      _board = board;
      if (reset) _history.clear();
      if (back && _history.isNotEmpty) _history.removeLast();
      if (_history.isEmpty || _history.last != id) _history.add(id);
    } catch (_) {
      if (_disposed || token != _request) return;
      _error = 'No se pudo cargar el tablero. Tu mensaje se conserva.';
    }
    if (_disposed || token != _request) return;
    _loading = false;
    _emit();
  }

  Future<void> goHome() => _load(profile.tableroPrincipalId, reset: true);
  Future<void> goBack() async {
    if (_history.length > 1) {
      await _load(_history[_history.length - 2], back: true);
    }
  }

  Future<void> retry() => initialize(keepBoard: true);

  Future<void> activate(Pictograma picture) async {
    if (_loading) return;
    final destination = picture.abreTableroDestino.value;
    if (destination != null) {
      await _load(destination.id);
      return;
    }
    _undo = null;
    _quickMessage = null;
    if (_settings.mode == CommunicationMode.direct) _phrase.clear();
    _phrase.add(picture);
    _emit();
    if (_settings.mode == CommunicationMode.direct || _settings.echoWords) {
      await audio.playAudioFisico(
        picture.familyVoice ?? '',
        textoTTS: picture.texto,
      );
    }
  }

  Future<void> speak() => audio.reproducirOracion([
    for (final p in _phrase) (text: p.texto, recording: p.familyVoice),
  ]);
  void removeLast() {
    if (_phrase.isEmpty) return;
    _undo = null;
    _phrase.removeLast();
    _emit();
  }

  Future<void> clear() async {
    if (_phrase.isEmpty) return;
    _undo = [..._phrase];
    _phrase.clear();
    _quickMessage = null;
    _emit();
    await audio.detenerOracion();
  }

  void undo() {
    if (_undo == null) return;
    _phrase.addAll(_undo!);
    _undo = null;
    _emit();
  }

  Future<void> quick(String message) async {
    _quickMessage = message;
    _emit();
    // El apoyo rápido usa la misma voz que esa palabra en el tablero.
    await audio.playAudioFisico(
      knownSupport(message)?.familyVoice ?? '',
      textoTTS: message,
    );
  }

  /// Retira el último apoyo mostrado al pasar a otra cosa.
  void dismissQuick() {
    if (_quickMessage == null) return;
    _quickMessage = null;
    _emit();
  }

  Future<void> toggleRest() async {
    _resting = !_resting;
    _emit();
    if (_resting) await quick('Quiero descansar');
  }

  @override
  void dispose() {
    _disposed = true;
    ++_request;
    unawaited(audio.detenerOracion());
    super.dispose();
  }
}
