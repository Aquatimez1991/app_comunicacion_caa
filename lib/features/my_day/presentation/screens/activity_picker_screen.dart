import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../board_templates/application/board_template_installer.dart';
import '../../data/day_words.dart';
import '../../domain/board_words.dart';
import '../../domain/day_agenda.dart';
import '../widgets/day_picture.dart';

/// Elegir actividades, en el orden en que van a pasar.
class ActivityPickerScreen extends StatefulWidget {
  final String title;
  final BoardWords words;
  const ActivityPickerScreen({
    super.key,
    required this.title,
    required this.words,
  });
  @override
  State<ActivityPickerScreen> createState() => _ActivityPickerScreenState();
}

class _ActivityPickerScreenState extends State<ActivityPickerScreen> {
  final _search = TextEditingController();
  final List<DayStep> _chosen = [];

  /// Con la foto de su tablero si ya la tiene.
  late final _usual = [
    for (final word in DayWords.all) widget.words.link(DayWords.step(word)),
  ];
  late final _board = () {
    final shown = {for (final step in _usual) step.picture};
    return [
      for (final picture in widget.words.all)
        if (!shown.contains(picture.id))
          DayStep(text: picture.texto, picture: picture.id),
    ];
  }();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<DayStep> _found(List<DayStep> steps) {
    final query = BoardTemplateInstaller.key(_search.text);
    return [
      for (final step in steps)
        if (BoardTemplateInstaller.key(
          widget.words.find(step).text,
        ).contains(query))
          step,
    ];
  }

  Widget _tile(DayStep step) {
    final word = widget.words.find(step);
    final position = _chosen.indexOf(step) + 1;
    final chosen = position > 0;
    void toggle() =>
        setState(() => chosen ? _chosen.remove(step) : _chosen.add(step));
    return Semantics(
      button: true,
      selected: chosen,
      label: chosen ? '${word.text}, $position.ª elegida' : word.text,
      onTap: toggle,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: chosen
                ? const BorderSide(color: AppTheme.accent, width: 3)
                : const BorderSide(color: Color(0xFFABB9AE)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: toggle,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  DayPicture(word, size: 56),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      word.text,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  if (chosen)
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: AppTheme.accent,
                      foregroundColor: Colors.white,
                      child: Text(
                        '$position',
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _section(String title, List<DayStep> steps) {
    if (steps.isEmpty) return const [];
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        sliver: SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240 * scale,
            mainAxisExtent: 72 + 24 * scale,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: steps.length,
          itemBuilder: (_, index) => _tile(steps[index]),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final usual = _found(_usual), board = _found(_board);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Buscar',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  ..._section('Actividades de un día', usual),
                  ..._section('Otras palabras de su tablero', board),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        '${usual.isEmpty && board.isEmpty ? 'No aparece con ese nombre. ' : ''}'
                        'Si falta una actividad, añádela en la pestaña Tablero, con su foto si quieres, y vuelve aquí.',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_chosen.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        _chosen
                            .map((s) => widget.words.find(s).text)
                            .join(' → '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  FilledButton(
                    onPressed: _chosen.isEmpty
                        ? null
                        : () => Navigator.pop(context, _chosen),
                    child: Text(switch (_chosen.length) {
                      0 => 'Elige en el orden en que van a pasar',
                      1 => 'Añadir 1 actividad',
                      final count => 'Añadir $count actividades',
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
