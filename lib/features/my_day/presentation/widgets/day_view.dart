import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/preferences/profile_settings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../application/day_controller.dart';
import '../../data/day_words.dart';
import '../../domain/day_agenda.dart';
import 'day_card.dart';
import 'day_picture.dart';

/// «Mi día» para el niño: qué toca ahora, qué viene después y «Terminé».
class DayView extends StatelessWidget {
  final DayController controller;
  final ProfileSettings settings;

  /// Se llama al tocar cualquier parte del día.
  final VoidCallback? onUse;
  const DayView({
    super.key,
    required this.controller,
    required this.settings,
    this.onUse,
  });

  VoidCallback _use(VoidCallback action) => () {
    onUse?.call();
    action();
  };

  Widget _card(DayEntry entry, {String? title, bool current = false}) =>
      DayCard(
        entry: entry,
        word: controller.word(entry.step),
        settings: settings,
        title: title,
        current: current,
        onTap: _use(() => controller.say(entry)),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final day = controller.day;
      if (day.entries.isEmpty) {
        return const _Message(
          'Hoy no hay nada preparado.',
          Icons.calendar_today_outlined,
        );
      }
      return LayoutBuilder(
        builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
          final cancelled = [if (!controller.wholeDay) ...day.cancelled];
          // La distribución depende de la pantalla, no del hueco: un aviso o
          // el mensaje de «Ayuda» no deben cambiar los botones de sitio.
          final screen = MediaQuery.sizeOf(context);
          if (screen.height < 260 * scale || box.maxHeight < 130 * scale) {
            // Sin altura para dejar fijo «Terminé», se desplaza todo.
            return SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  _content(context, day, cancelled, box.maxWidth - 24, 0),
                  const SizedBox(height: 12),
                  _buttons(context, day, Axis.horizontal),
                ],
              ),
            );
          }
          // En un teléfono tumbado, los botones van al lado.
          final beside = screen.height < 480 && screen.width > 600;
          // Con ancho de sobra, «Hoy no» va junto a «Terminé» y las imágenes
          // aprovechan esa altura.
          final corner =
              !beside && screen.width > 800 * scale && cancelled.isNotEmpty;
          final buttons = _buttons(
            context,
            day,
            beside ? Axis.vertical : Axis.horizontal,
          );
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Flex(
              direction: beside ? Axis.horizontal : Axis.vertical,
              // Abajo, que es lo que no se mueve.
              crossAxisAlignment: beside
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) => _content(
                      context,
                      day,
                      corner ? const [] : cancelled,
                      box.maxWidth,
                      box.maxHeight,
                    ),
                  ),
                ),
                const SizedBox(width: 12, height: 12),
                if (corner)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: _cancelled(
                          cancelled,
                          _Measure(context, settings),
                        ),
                      ),
                      const SizedBox(width: 12),
                      buttons,
                      const SizedBox(width: 12),
                      const Spacer(),
                    ],
                  )
                else
                  buttons,
              ],
            ),
          );
        },
      );
    },
  );

  /// Las imágenes aprovechan [height]. Si no cabe, se desplaza: nada se
  /// encoge ni se corta.
  Widget _content(
    BuildContext context,
    Day day,
    List<DayEntry> cancelled,
    double width,
    double height,
  ) {
    final measure = _Measure(context, settings);
    final screen = MediaQuery.sizeOf(context);
    final wide = screen.width > screen.height;
    final minimum = controller.wholeDay
        ? _WholeDay.minimum(this, day, wide, width, measure)
        : _nowAndNextMinimum(day, cancelled, wide, width, measure);
    final used = math.max(minimum, height);
    return SingleChildScrollView(
      child: SizedBox(
        width: width,
        height: used,
        child: controller.wholeDay
            ? _WholeDay(this, day, wide, width, used, measure)
            : _nowAndNext(day, cancelled, wide, width, used, measure),
      ),
    );
  }

  // --- Ahora y después

  static const _gap = 12.0;

  Widget _nowAndNext(
    Day day,
    List<DayEntry> cancelled,
    bool wide,
    double width,
    double height,
    _Measure measure,
  ) {
    final now = day.current, next = day.following;
    final cards = height - _cancelledHeight(cancelled, measure);
    // «Después» ocupa dos quintas partes, o lo que necesite si no hay sitio.
    final nextSize = next == null
        ? 0.0
        : wide
        ? (width - _gap) * .4
        : math.max((cards - _gap) * .4, _cardHeight(next, width, measure));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (now == null)
          const Expanded(
            child: _Message('Ya está todo por hoy.', Icons.check_circle),
          )
        else
          Expanded(
            child: Flex(
              direction: wide ? Axis.horizontal : Axis.vertical,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _card(now, title: 'Ahora', current: true)),
                if (next != null) ...[
                  const SizedBox(width: _gap, height: _gap),
                  SizedBox(
                    width: wide ? nextSize : null,
                    height: wide ? null : nextSize,
                    child: _card(next, title: 'Después'),
                  ),
                ],
              ],
            ),
          ),
        if (cancelled.isNotEmpty) ...[
          const SizedBox(height: _gap),
          _cancelled(cancelled, measure),
        ],
      ],
    );
  }

  Widget _cancelled(List<DayEntry> entries, _Measure measure) => SizedBox(
    height: _cancelledHeight(entries, measure) - _gap,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(width: _gap),
      itemBuilder: (_, index) => SizedBox(
        width: _cancelledWidth(entries, measure),
        child: DayCard(
          entry: entries[index],
          word: controller.word(entries[index].step),
          settings: settings,
          row: true,
          rowImage: _cancelledImage,
          onTap: _use(() => controller.say(entries[index])),
        ),
      ),
    ),
  );

  double _cardHeight(DayEntry entry, double width, _Measure measure) =>
      measure.card(
        controller.word(entry.step).text,
        width,
        titled: true,
        noted: entry.added,
      );

  double _nowAndNextMinimum(
    Day day,
    List<DayEntry> cancelled,
    bool wide,
    double width,
    _Measure measure,
  ) {
    final now = day.current, next = day.following;
    final cards = now == null
        ? 140.0
        : next == null
        ? _cardHeight(now, width, measure)
        : wide
        ? math.max(
            _cardHeight(now, (width - _gap) * .6, measure),
            _cardHeight(next, (width - _gap) * .4, measure),
          )
        : _cardHeight(now, width, measure) +
              _gap +
              _cardHeight(next, width, measure);
    return cards + _cancelledHeight(cancelled, measure);
  }

  static const _cancelledImage = 56.0;

  double _cancelledWidth(List<DayEntry> entries, _Measure measure) =>
      DayCard.chrome +
      _cancelledImage +
      DayCard.gap * 2 +
      math.max(measure.widest(_texts(entries)), measure.note.width);

  /// Con su separación.
  double _cancelledHeight(List<DayEntry> entries, _Measure measure) =>
      entries.isEmpty
      ? 0
      : _gap +
            measure.row(
              _texts(entries),
              _cancelledWidth(entries, measure),
              image: _cancelledImage,
            );

  Iterable<String> _texts(Iterable<DayEntry> entries) =>
      entries.map((e) => controller.word(e.step).text);

  // --- Terminé

  Widget _buttons(BuildContext context, Day day, Axis direction) => Wrap(
    direction: direction,
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 12,
    runSpacing: 8,
    children: [
      if (day.current != null)
        FilledButton(
          onPressed: _use(controller.finish),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.fromLTRB(10, 8, 28, 8),
            textStyle: Theme.of(context).textTheme.titleLarge,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: DayPicture(controller.word(DayWords.done), size: 44),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(child: Text(controller.word(DayWords.done).text)),
            ],
          ),
        ),
      // Su sitio no cambia aunque todavía no haya nada que deshacer.
      Visibility(
        visible: day.canUndo,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: OutlinedButton.icon(
          onPressed: _use(controller.undo),
          icon: const Icon(Icons.undo),
          label: const Text('Deshacer'),
        ),
      ),
    ],
  );
}

/// El día entero, en el orden de siempre: tira en horizontal, lista en
/// vertical. Lo que toca ahora queda siempre a la vista.
class _WholeDay extends StatefulWidget {
  final DayView view;
  final Day day;
  final bool wide;
  final double width, height;
  final _Measure measure;
  const _WholeDay(
    this.view,
    this.day,
    this.wide,
    this.width,
    this.height,
    this.measure,
  );

  static double _strip(DayView view, Day day, double width, _Measure measure) =>
      math.max(
        168,
        math.min(
          width,
          math.max(
                measure.widest(view._texts(day.entries)),
                measure.note.width,
              ) +
              DayCard.chrome,
        ),
      );

  /// El texto va al lado de la imagen, salvo que una palabra no quepa.
  static bool _beside(DayView view, Day day, double width, _Measure measure) =>
      measure.widest(view._texts(day.entries)) <=
      width - DayCard.chrome - DayCard.minImage - DayCard.gap * 2;

  static double _extent(DayView view, Day day, double width, _Measure measure) {
    if (_beside(view, day, width, measure)) {
      return measure.row(view._texts(day.entries), width);
    }
    return view
        ._texts(day.entries)
        .map((text) => measure.card(text, width, noted: true))
        .reduce(math.max);
  }

  static double minimum(
    DayView view,
    Day day,
    bool wide,
    double width,
    _Measure measure,
  ) => wide
      ? view
            ._texts(day.entries)
            .map(
              (text) => measure.card(
                text,
                _strip(view, day, width, measure),
                noted: true,
              ),
            )
            .reduce(math.max)
      : _extent(view, day, width, measure) * 1.5;

  @override
  State<_WholeDay> createState() => _WholeDayState();
}

class _WholeDayState extends State<_WholeDay> {
  final _scroll = ScrollController();
  static const _gap = 12.0;

  double get _extent => widget.wide
      // Con más altura, imágenes más grandes.
      ? math.max(
          _WholeDay._strip(
            widget.view,
            widget.day,
            widget.width,
            widget.measure,
          ),
          math.min(widget.height * .62, 220),
        )
      : _WholeDay._extent(
          widget.view,
          widget.day,
          widget.width,
          widget.measure,
        );

  @override
  void initState() {
    super.initState();
    _follow(jump: true);
  }

  @override
  void didUpdateWidget(_WholeDay old) {
    super.didUpdateWidget(old);
    if (old.wide != widget.wide) {
      _follow(jump: true);
    } else if (old.day.now != widget.day.now) {
      _follow();
    }
  }

  /// Deja a la vista lo que toca ahora, con lo anterior justo antes.
  void _follow({bool jump = false}) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        final now = widget.day.now < 0
            ? widget.day.entries.length
            : widget.day.now;
        final step = _extent + _gap;
        // Lo anterior solo se enseña si caben los dos.
        final before = _scroll.position.viewportDimension < step * 2 ? 0 : 1;
        final target = ((now - before) * step).clamp(
          0.0,
          _scroll.position.maxScrollExtent,
        );
        if (jump ||
            !widget.view.settings.motion ||
            MediaQuery.disableAnimationsOf(context)) {
          _scroll.jumpTo(target);
        } else {
          _scroll.animateTo(
            target,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
          );
        }
      });

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view, day = widget.day;
    final row =
        !widget.wide &&
        _WholeDay._beside(view, day, widget.width, widget.measure);
    return ListView.builder(
      key: ValueKey(widget.wide),
      controller: _scroll,
      scrollDirection: widget.wide ? Axis.horizontal : Axis.vertical,
      itemExtent: _extent + _gap,
      itemCount: day.entries.length,
      itemBuilder: (_, index) {
        final entry = day.entries[index];
        return Padding(
          padding: widget.wide
              ? const EdgeInsets.only(right: _gap)
              : const EdgeInsets.only(bottom: _gap),
          child: DayCard(
            entry: entry,
            word: view.controller.word(entry.step),
            settings: view.settings,
            current: index == day.now,
            row: row,
            onTap: view._use(() => view.controller.say(entry)),
          ),
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  final IconData icon;
  const _Message(this.text, this.icon);
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: AppTheme.accent),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24),
          ),
        ],
      ),
    ),
  );
}

/// Mide los textos con el tamaño real, para reservar lo que necesitan.
class _Measure {
  final ProfileSettings settings;
  final TextScaler _scaler;
  final TextStyle _base;
  _Measure(BuildContext context, this.settings)
    : _scaler = MediaQuery.textScalerOf(context),
      _base = DefaultTextStyle.of(context).style;

  Size _size(String text, TextStyle style, [double width = double.infinity]) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: _base.merge(style)),
      textDirection: TextDirection.ltr,
      textScaler: _scaler,
    )..layout(maxWidth: width);
    final size = painter.size;
    painter.dispose();
    return size;
  }

  late final note = _size('Nuevo hoy', DayCard.noteStyle);
  late final _title = _size(
    'DESPUÉS',
    DayCard.noteStyle.copyWith(fontSize: 20),
  );

  /// La palabra más ancha, que nunca debe partirse.
  double widest(Iterable<String> texts) => texts
      .expand((text) => DayCard.shown(settings, text).split(' '))
      .map((word) => _size(word, DayCard.labelStyle(settings)).width + 1)
      .fold(0, math.max);

  double _label(String text, double width, {bool large = false}) => _size(
    DayCard.shown(settings, text),
    DayCard.labelStyle(settings, large: large),
    width,
  ).height;

  double card(
    String text,
    double width, {
    bool titled = false,
    bool noted = false,
  }) =>
      DayCard.chrome +
      DayCard.minImage +
      DayCard.gap +
      _label(text, width - DayCard.chrome, large: titled) +
      (titled ? _title.height : 0) +
      (noted ? note.height : 0);

  double row(
    Iterable<String> texts,
    double width, {
    double image = DayCard.minImage,
  }) {
    final space = width - DayCard.chrome - image - DayCard.gap * 2;
    return DayCard.chrome +
        texts
            .map((text) => _label(text, space) + note.height)
            .fold(image, math.max);
  }
}
