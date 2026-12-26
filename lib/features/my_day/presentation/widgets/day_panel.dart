import 'package:flutter/material.dart';
import '../../../../core/database/models/perfil_nino.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/pictograma.dart';
import '../../data/day_store.dart';
import '../../data/day_words.dart';
import '../../domain/board_words.dart';
import '../../domain/day_agenda.dart';
import '../screens/activity_picker_screen.dart';
import 'day_picture.dart';

const _weekdays = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

/// Pestaña de adulto: preparar los días y ajustar el de hoy.
class DayPanel extends StatefulWidget {
  final PerfilNino profile;
  final List<Pictograma> pictures;
  final DayStore? store;
  final DateTime Function() clock;
  const DayPanel({
    super.key,
    required this.profile,
    required this.pictures,
    this.store,
    this.clock = DateTime.now,
  });
  @override
  State<DayPanel> createState() => _DayPanelState();
}

class _DayPanelState extends State<DayPanel> {
  late final _store = widget.store ?? DayStore.instance;
  DayAgenda? _agenda;
  String? _error;

  BoardWords get _words => BoardWords(widget.pictures);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final agenda = await _store.load(widget.profile.id);
      if (mounted) {
        setState(() {
          _agenda = agenda;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'No se pudieron recuperar los días preparados. El tablero se conserva.',
        );
      }
    }
  }

  /// Cada cambio se ve y se guarda en el momento.
  Future<void> _apply(DayAgenda agenda) async {
    setState(() {
      _agenda = agenda;
      _error = null;
    });
    try {
      await _store.save(widget.profile.id, agenda);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo guardar el último cambio.');
      }
    }
  }

  Future<List<DayStep>> _pick(String title) async =>
      await Navigator.of(context).push<List<DayStep>>(
        MaterialPageRoute(
          builder: (_) => ActivityPickerScreen(title: title, words: _words),
        ),
      ) ??
      const [];

  Future<String?> _askName(String title, [String name = '']) =>
      showDialog<String>(
        context: context,
        builder: (_) => _NameDialog(title: title, name: name),
      );

  Future<void> _start() {
    final words = _words;
    var agenda = _agenda!;
    for (final plan in DayWords.examples) {
      agenda = agenda.addPlan(
        plan.copyWith(steps: plan.steps.map(words.link).toList()),
      );
    }
    return _apply(agenda);
  }

  Future<void> _addPlan() async {
    final name = await _askName('Nombre del día');
    if (name == null || !mounted) return;
    final agenda = _agenda!;
    await _apply(
      agenda.addPlan(
        DayPlan(
          name: name,
          // El primero sirve para toda la semana, hasta que haya otros.
          weekdays: agenda.plans.isEmpty ? {1, 2, 3, 4, 5, 6, 7} : const {},
        ),
      ),
    );
  }

  Future<void> _removePlan(DayPlan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Quitar «${plan.name}»'),
        content: const Text(
          'Se quitan sus actividades de «Mi día». Su tablero no cambia.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Conservar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _apply(_agenda!.removePlan(plan.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final agenda = _agenda;
    if (agenda == null) {
      return Center(
        child: _error == null
            ? const CircularProgressIndicator()
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          onPressed: _load,
                          child: const Text('Reintentar'),
                        ),
                        OutlinedButton(
                          onPressed: () => _apply(const DayAgenda()),
                          child: const Text('Preparar los días de nuevo'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      );
    }
    final date = widget.clock();
    final words = _words;
    final theme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('El día de ${widget.profile.nombre}', style: theme.headlineSmall),
        const SizedBox(height: 8),
        const Text(
          'Muestra qué toca ahora y qué viene después, sin horas ni avisos. '
          'Lo abre con el botón «Mi día», arriba en su tablero, y pasa al siguiente con «Terminé».',
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(_error!, style: const TextStyle(color: Color(0xFF8D3029))),
                TextButton(
                  onPressed: () => _apply(agenda),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        const SizedBox(height: 20),
        if (agenda.plans.isEmpty) ...[
          const Text(
            'El botón aparecerá cuando prepares el primer día.',
            style: TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.auto_awesome_outlined),
                label: const Text('Empezar con un ejemplo'),
              ),
              OutlinedButton.icon(
                onPressed: _addPlan,
                icon: const Icon(Icons.add),
                label: const Text('Empezar en blanco'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'El ejemplo trae un día de colegio y un fin de semana con las fotos y voces de su tablero. '
            'Después cambias lo que quieras.',
          ),
        ] else ...[
          _today(agenda, date, words),
          const SizedBox(height: 24),
          Text('Cómo lo ve', style: theme.titleLarge),
          const SizedBox(height: 8),
          RadioGroup<bool>(
            groupValue: agenda.wholeDay,
            onChanged: (value) => _apply(agenda.show(wholeDay: value!)),
            child: const Column(
              children: [
                RadioListTile(
                  value: false,
                  title: Text('Ahora y después'),
                  subtitle: Text('Solo dos imágenes grandes. Para empezar.'),
                ),
                RadioListTile(
                  value: true,
                  title: Text('Todo el día'),
                  subtitle: Text('Todas las actividades, en orden.'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Los días de siempre', style: theme.titleLarge),
          const SizedBox(height: 4),
          const Text('Cada día de la semana tiene un solo día preparado.'),
          const SizedBox(height: 8),
          for (final plan in agenda.plans) _plan(agenda, plan, words),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: _addPlan,
              icon: const Icon(Icons.add),
              label: const Text('Preparar otro día'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _today(DayAgenda agenda, DateTime date, BoardWords words) {
    final day = agenda.day(date);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hoy, ${_weekdays[date.weekday - 1]}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              day.entries.isEmpty
                  ? 'Hoy no tiene nada preparado. Marca su día de la semana más abajo o añade algo solo para hoy.'
                  : 'Si algo cambia, avísalo aquí. «Hoy no» lo deja tachado para que vea el cambio. '
                        'Mañana todo vuelve a ser como siempre.',
            ),
            const SizedBox(height: 8),
            for (final (index, entry) in day.entries.indexed)
              _Activity(
                key: ValueKey(entry.step.id),
                word: words.find(entry.step),
                note: index == day.now
                    ? 'Ahora'
                    : switch (entry.status) {
                        DayStatus.done => 'Hecho',
                        DayStatus.skipped => 'Hoy no',
                        DayStatus.pending => entry.added ? 'Nuevo hoy' : null,
                      },
                highlighted: index == day.now,
                onMove: (delta) => _apply(agenda.moveToday(date, index, delta)),
                first: index == 0,
                last: index == day.entries.length - 1,
                actions: [
                  if (index != day.now)
                    TextButton(
                      onPressed: () => _apply(agenda.goTo(date, entry.step.id)),
                      child: const Text('Toca ahora'),
                    ),
                  if (entry.added)
                    TextButton(
                      onPressed: () =>
                          _apply(agenda.removeToday(date, entry.step.id)),
                      child: const Text('Quitar'),
                    )
                  else
                    TextButton(
                      onPressed: () =>
                          _apply(agenda.toggleSkipped(date, entry.step.id)),
                      child: Text(
                        entry.status == DayStatus.skipped ? 'Sí hoy' : 'Hoy no',
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final steps = await _pick('Solo para hoy');
                    if (steps.isEmpty || !mounted) return;
                    await _apply(_agenda!.addToday(date, steps));
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Añadir solo hoy'),
                ),
                if (day.changed)
                  TextButton.icon(
                    onPressed: () => _apply(agenda.restoreToday(date)),
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Volver al día de siempre'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _plan(DayAgenda agenda, DayPlan plan, BoardWords words) => Card(
    key: ValueKey('plan/${plan.id}'),
    clipBehavior: Clip.antiAlias,
    child: ExpansionTile(
      key: PageStorageKey('plan/${plan.id}'),
      initiallyExpanded: plan.steps.isEmpty,
      title: Text(plan.name, style: const TextStyle(fontSize: 20)),
      subtitle: Text(
        '${_days(plan.weekdays)} · ${switch (plan.steps.length) {
          0 => 'sin actividades',
          1 => '1 actividad',
          final count => '$count actividades',
        }}',
      ),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final (index, name) in _weekdays.indexed)
              FilterChip(
                label: Text(_capitalized(name)),
                selected: plan.weekdays.contains(index + 1),
                onSelected: (_) =>
                    _apply(agenda.toggleWeekday(plan.id, index + 1)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (final (index, step) in plan.steps.indexed)
          _Activity(
            key: ValueKey(step.id),
            word: words.find(step),
            onMove: (delta) => _apply(agenda.moveStep(plan.id, index, delta)),
            first: index == 0,
            last: index == plan.steps.length - 1,
            actions: [
              TextButton(
                onPressed: () => _apply(agenda.removeStep(plan.id, step.id)),
                child: const Text('Quitar'),
              ),
            ],
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: () async {
                final steps = await _pick(plan.name);
                if (steps.isEmpty || !mounted) return;
                await _apply(_agenda!.addSteps(plan.id, steps));
              },
              icon: const Icon(Icons.add),
              label: const Text('Añadir actividades'),
            ),
            TextButton(
              onPressed: () async {
                final name = await _askName('Cambiar el nombre', plan.name);
                if (name == null || !mounted) return;
                await _apply(_agenda!.renamePlan(plan.id, name));
              },
              child: const Text('Cambiar el nombre'),
            ),
            TextButton(
              onPressed: () => _removePlan(plan),
              child: const Text('Quitar este día'),
            ),
          ],
        ),
      ],
    ),
  );

  static String _capitalized(String text) =>
      text[0].toUpperCase() + text.substring(1);

  /// «lunes a viernes», «sábado y domingo», «lunes, jueves».
  static String _days(Set<int> weekdays) {
    final days = weekdays.toList()..sort();
    if (days.isEmpty) return 'Ningún día de la semana';
    if (days.length == 7) return 'Toda la semana';
    final names = [for (final day in days) _weekdays[day - 1]];
    final text = days.length > 2 && days.last - days.first == days.length - 1
        ? '${names.first} a ${names.last}'
        : names.length == 1
        ? names.single
        : '${names.take(names.length - 1).join(', ')} y ${names.last}';
    return _capitalized(text);
  }
}

/// Fila de una actividad en el panel del adulto.
class _Activity extends StatelessWidget {
  final DayWord word;
  final String? note;
  final bool highlighted, first, last;
  final ValueChanged<int> onMove;
  final List<Widget> actions;
  const _Activity({
    super.key,
    required this.word,
    required this.onMove,
    required this.first,
    required this.last,
    required this.actions,
    this.note,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final name = Row(
      children: [
        DayPicture(word, size: 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(word.text, style: const TextStyle(fontSize: 18)),
              if (note != null)
                Text(
                  note!,
                  style: TextStyle(
                    fontWeight: highlighted ? FontWeight.w700 : null,
                    color: highlighted ? AppTheme.accent : null,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    final controls = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ...actions,
        IconButton(
          tooltip: 'Mover ${word.text} antes',
          onPressed: first ? null : () => onMove(-1),
          icon: const Icon(Icons.arrow_upward),
        ),
        IconButton(
          tooltip: 'Mover ${word.text} después',
          onPressed: last ? null : () => onMove(1),
          icon: const Icon(Icons.arrow_downward),
        ),
      ],
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFDCE4DC))),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: LayoutBuilder(
          builder: (context, box) =>
              box.maxWidth < 560 ||
                  MediaQuery.textScalerOf(context).scale(16) > 21
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [name, controls],
                )
              : Row(
                  children: [
                    Expanded(child: name),
                    controls,
                  ],
                ),
        ),
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  final String title, name;
  const _NameDialog({required this.title, required this.name});
  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _accept() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _name,
      autofocus: true,
      maxLength: 40,
      textCapitalization: TextCapitalization.sentences,
      onSubmitted: (_) => _accept(),
      decoration: const InputDecoration(
        labelText: 'Nombre',
        hintText: 'Día de terapia, vacaciones…',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _accept, child: const Text('Guardar')),
    ],
  );
}
