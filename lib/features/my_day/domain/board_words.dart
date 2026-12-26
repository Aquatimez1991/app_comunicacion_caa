import '../../../core/audio/audio_service.dart';
import '../../../shared/models/family_voice.dart';
import '../../../shared/models/pictograma.dart';
import '../../board_templates/application/board_template_installer.dart';
import 'day_agenda.dart';

/// Una actividad como la conoce el niño: el nombre, la imagen y la voz de su
/// tablero si está en él; si no, el símbolo incluido.
class DayWord {
  final String text;
  final Pictograma? picture;
  final String? symbol;
  const DayWord(this.text, {this.picture, this.symbol});

  /// Con [pause] se dice con la entonación de una frase que sigue.
  Utterance spoken([String pause = '']) =>
      (text: '$text$pause', recording: picture?.familyVoice);
}

/// Palabras del tablero de un perfil, sin las carpetas.
class BoardWords {
  final List<Pictograma> all;
  final Map<int, Pictograma> _byId;
  final Map<String, Pictograma> _byText;
  BoardWords(Iterable<Pictograma> pictures)
    : this._([
        for (final p in pictures)
          if (p.abreTableroDestino.value == null) p,
      ]);
  BoardWords._(this.all)
    : _byId = {for (final p in all) p.id: p},
      // Si se repite, vale la primera: la del tablero principal.
      _byText = {
        for (final p in all.reversed) BoardTemplateInstaller.key(p.texto): p,
      };

  DayWord find(DayStep step) {
    final picture =
        _byId[step.picture] ?? _byText[BoardTemplateInstaller.key(step.text)];
    return DayWord(
      picture?.texto ?? step.text,
      picture: picture,
      symbol: step.symbol,
    );
  }

  /// La actividad, unida a su pictograma si está en el tablero.
  DayStep link(DayStep step) => DayStep(
    text: step.text,
    picture: find(step).picture?.id,
    symbol: step.symbol,
  );
}
