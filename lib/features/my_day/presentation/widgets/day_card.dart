import 'package:flutter/material.dart';
import '../../../../core/preferences/profile_settings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/board_words.dart';
import '../../domain/day_agenda.dart';
import 'day_picture.dart';

const _notToday = Color(0xFFA3352B);

/// Una actividad del día. Al tocarla se escucha.
class DayCard extends StatelessWidget {
  final DayEntry entry;
  final DayWord word;
  final ProfileSettings settings;

  /// «Ahora» o «Después»; sin él, su estado se ve en la imagen.
  final String? title;
  final bool current;

  /// Imagen a la izquierda del nombre, para las filas en vertical.
  final bool row;
  final double rowImage;
  final VoidCallback onTap;
  const DayCard({
    super.key,
    required this.entry,
    required this.word,
    required this.settings,
    required this.onTap,
    this.title,
    this.current = false,
    this.row = false,
    this.rowImage = minImage,
  });

  static const padding = 10.0, gap = 8.0, border = 5.0, minImage = 88.0;

  /// Lo que ocupa en ancho todo salvo el texto.
  static const chrome = 2 * (padding + border);

  static String shown(ProfileSettings settings, String text) =>
      settings.uppercase ? text.toUpperCase() : text;
  static TextStyle labelStyle(ProfileSettings settings, {bool large = false}) =>
      TextStyle(
        fontSize: settings.labelSize + (large ? 4 : 0),
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: AppTheme.ink,
      );
  static const noteStyle = TextStyle(
    fontSize: 16,
    height: 1.25,
    fontWeight: FontWeight.w700,
    color: AppTheme.accent,
  );

  Widget _noteText(String note) => Text(
    note,
    textAlign: row ? TextAlign.start : TextAlign.center,
    style: noteStyle.copyWith(
      color: entry.status == DayStatus.skipped ? _notToday : null,
    ),
  );

  String? get _note => entry.status == DayStatus.skipped
      ? 'Hoy no'
      : entry.added && entry.status == DayStatus.pending
      ? 'Nuevo hoy'
      : null;

  @override
  Widget build(BuildContext context) {
    final skipped = entry.status == DayStatus.skipped;
    final done = entry.status == DayStatus.done;
    final note = _note;
    final image = Stack(
      fit: StackFit.expand,
      children: [
        Opacity(opacity: done || skipped ? .4 : 1, child: DayPicture(word)),
        if (skipped) const CustomPaint(painter: _CrossPainter()),
        if (done)
          const Align(
            alignment: Alignment.bottomRight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.check_circle, size: 36, color: AppTheme.accent),
            ),
          ),
      ],
    );
    final label = Text(
      shown(settings, word.text),
      textAlign: row ? TextAlign.start : TextAlign.center,
      style: labelStyle(settings, large: title != null),
    );
    return Semantics(
      button: true,
      label: [
        if (title != null)
          '$title:'
        else if (current)
          'Ahora:'
        else if (done)
          'Hecho:'
        else if (skipped)
          'Hoy no:',
        word.text,
        if (note == 'Nuevo hoy') '· Nuevo hoy',
      ].join(' '),
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: done || skipped ? AppTheme.surface : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: current
                ? const BorderSide(color: AppTheme.accent, width: border)
                : const BorderSide(color: Color(0xFFABB9AE)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            splashFactory:
                settings.motion && !MediaQuery.disableAnimationsOf(context)
                ? InkRipple.splashFactory
                : NoSplash.splashFactory,
            child: Padding(
              padding: const EdgeInsets.all(padding + border),
              child: row
                  ? Row(
                      children: [
                        SizedBox(width: rowImage, child: image),
                        const SizedBox(width: gap * 2),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              label,
                              if (note != null) _noteText(note),
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (title case final title?)
                          Text(
                            shown(settings, title),
                            textAlign: TextAlign.center,
                            style: noteStyle.copyWith(
                              fontSize: 20,
                              color: current ? null : const Color(0xFF43594D),
                            ),
                          ),
                        Expanded(child: image),
                        const SizedBox(height: gap),
                        label,
                        if (note != null) _noteText(note),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CrossPainter extends CustomPainter {
  const _CrossPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * .8;
    final box = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    );
    final line = Paint()
      ..color = _notToday
      ..strokeWidth = side * .07
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(box.topLeft, box.bottomRight, line)
      ..drawLine(box.topRight, box.bottomLeft, line);
  }

  @override
  bool shouldRepaint(_CrossPainter old) => false;
}
