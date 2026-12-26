import 'dart:async';
import 'package:flutter/material.dart' show ChangeNotifier, DateUtils;
import '../../../core/audio/audio_service.dart';
import '../../../shared/models/pictograma.dart';
import '../data/day_store.dart';
import '../data/day_words.dart';
import '../domain/board_words.dart';
import '../domain/day_agenda.dart';

/// «Mi día» tal como lo usa el niño.
class DayController extends ChangeNotifier {
  final int profileId;
  final AudioService audio;
  final DayStore store;
  final DateTime Function() clock;
  DayController({
    required this.profileId,
    required this.audio,
    DayStore? store,
    this.clock = DateTime.now,
  }) : store = store ?? DayStore.instance;

  DayAgenda _agenda = const DayAgenda();
  BoardWords _words = BoardWords(const []);
  late DateTime _date = clock();
  DateTime? _finishedAt;
  bool _disposed = false;
  String? _error;

  String? get error => _error;
  bool get available => _agenda.isUsed(_date);
  bool get wholeDay => _agenda.wholeDay;
  Day get day => _agenda.day(_date);
  DayWord word(DayStep step) => _words.find(step);

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  /// Un fallo aquí nunca impide usar el comunicador.
  Future<void> load(Iterable<Pictograma> pictures) async {
    _words = BoardWords(pictures);
    _date = clock();
    try {
      _agenda = await store.load(profileId);
      _error = null;
    } catch (_) {
      _agenda = const DayAgenda();
    }
    _emit();
  }

  /// Pasa al día siguiente si ya ha cambiado la fecha.
  void refresh() {
    final now = clock();
    if (DateUtils.isSameDay(now, _date)) return;
    _date = now;
    _emit();
  }

  Future<void> finish() async {
    refresh();
    final now = clock();
    // Un toque repetido no debe saltarse una actividad.
    final repeated =
        _finishedAt != null &&
        now.difference(_finishedAt!).abs() < const Duration(seconds: 1);
    if (day.current == null || repeated) return;
    _finishedAt = now;
    _change(_agenda.finish(_date));
    // Decir lo que viene ayuda a cambiar de actividad.
    await audio.reproducirOracion([
      word(DayWords.done).spoken('.'),
      if (day.current case final current?) ...[
        word(DayWords.now).spoken(','),
        word(current.step).spoken(),
      ],
    ]);
  }

  Future<void> undo() async {
    refresh();
    _finishedAt = null;
    _change(_agenda.undo(_date));
    await audio.detenerOracion();
  }

  Future<void> say(DayEntry entry) => audio.reproducirOracion([
    if (entry.status == DayStatus.skipped) (text: 'Hoy no.', recording: null),
    word(entry.step).spoken(),
  ]);

  void _change(DayAgenda agenda) {
    _agenda = agenda;
    _error = null;
    _emit();
    unawaited(_save(agenda));
  }

  Future<void> _save(DayAgenda agenda) async {
    try {
      await store.save(profileId, agenda);
    } catch (_) {
      _error = 'No se pudo guardar por dónde va el día.';
      _emit();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
