import '../../../../core/preferences/profile_settings.dart';
import '../../../../shared/models/pictograma.dart';
import '../../../../shared/models/tablero.dart';

class ComunicadorState {
  final Tablero? board;
  final List<Pictograma?> slots;
  final List<Pictograma> phrase;
  final ProfileSettings settings;
  final bool loading;
  final bool resting;
  final bool canUndo;
  final bool canGoBack;
  final String? error;
  final String? quickMessage;
  const ComunicadorState({
    required this.board,
    required this.slots,
    required this.phrase,
    required this.settings,
    required this.loading,
    required this.resting,
    required this.canUndo,
    required this.canGoBack,
    this.error,
    this.quickMessage,
  });
}
