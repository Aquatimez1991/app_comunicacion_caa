import 'package:flutter/material.dart';
import '../../../core/database/isar_repository.dart';
import '../../../core/database/models/perfil_nino.dart';
import '../../../shared/widgets/bundled_pictogram.dart';
import '../application/board_template_installer.dart';
import '../data/default_board_catalog.dart';
import '../domain/board_template.dart';

class TemplateLibrary extends StatefulWidget {
  final IsarRepository repository;
  final PerfilNino profile;
  final Future<void> Function() onInstalled;
  final ValueChanged<bool>? onBusyChanged;
  const TemplateLibrary({
    super.key,
    required this.repository,
    required this.profile,
    required this.onInstalled,
    this.onBusyChanged,
  });
  @override
  State<TemplateLibrary> createState() => _TemplateLibraryState();
}

class _TemplateLibraryState extends State<TemplateLibrary> {
  String? _progress, _result;
  bool _busy = false;
  Future<void> _preview(BoardTemplate template) async {
    final selected = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(template.title),
        content: SizedBox(
          width: 640,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(template.description),
                const SizedBox(height: 16),
                Text(
                  '${template.total} casillas, incluidas las carpetas. Puedes editarlas después.',
                ),
                const SizedBox(height: 16),
                const Text(
                  'Núcleo de comunicación',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: template.core
                      .map(
                        (w) => Chip(
                          avatar: BundledPictogram(w.search, size: 24),
                          label: Text(w.text),
                        ),
                      )
                      .toList(),
                ),
                for (final category in template.categories)
                  ExpansionTile(
                    title: Text(category.title),
                    leading: BundledPictogram(category.search, size: 32),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: category.words
                              .map(
                                (w) => Chip(
                                  avatar: BundledPictogram(w.search, size: 24),
                                  label: Text(w.text),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 16),
                const Text(
                  'Se conserva el tablero actual. Solo se añaden palabras que faltan; '
                  'las casillas conocidas permanecen en su lugar. Revisa que los símbolos y mensajes '
                  'sean familiares y adecuados para quien lo utiliza.',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Añadir al tablero'),
          ),
        ],
      ),
    );
    if (selected != true || !mounted) return;
    setState(() {
      _busy = true;
      _result = null;
      _progress = 'Preparando recursos locales';
    });
    widget.onBusyChanged?.call(true);
    try {
      final result = await BoardTemplateInstaller(widget.repository).install(
        widget.profile,
        template,
        onProgress: (message) {
          if (mounted) setState(() => _progress = message);
        },
      );
      await widget.onInstalled();
      if (!mounted) return;
      setState(
        () => _result =
            '${result.added} casillas añadidas. '
            '${result.skipped} existentes u omitidas.'
            '${result.conflicts.isEmpty ? '' : '\nSe conservaron sin modificar: ${result.conflicts.join(', ')}. Revisa esas carpetas.'}',
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _result =
              'No se pudo completar la instalación. '
              'El tablero anterior se conserva. Puedes reintentar.',
        );
      }
    } finally {
      widget.onBusyChanged?.call(false);
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(
        'Un punto de partida para comunicarse',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 8),
      const Text(
        'Elige una plantilla o crea el tablero a su modo desde la pestaña Tablero. '
        'No hay un tamaño ni un vocabulario universal. Estas plantillas también permiten '
        'rechazar, preguntar, comentar y expresar cómo se siente la persona.',
      ),
      const SizedBox(height: 16),
      if (_busy) ...[
        const LinearProgressIndicator(),
        const SizedBox(height: 8),
        Text(_progress!),
      ],
      if (_result != null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Semantics(liveRegion: true, child: Text(_result!)),
        ),
      for (final template in DefaultBoardCatalog.all)
        Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  template.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(template.description),
                const SizedBox(height: 8),
                Text(
                  '${template.core.length} palabras en el núcleo · ${template.categories.length} categorías · ${template.total} casillas',
                ),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: _busy ? null : () => _preview(template),
                  icon: const Icon(Icons.preview_outlined),
                  label: const Text('Ver vocabulario y símbolos'),
                ),
              ],
            ),
          ),
        ),
      const Text(
        'Pictogramas: Sergio Palao · ARASAAC · Gobierno de Aragón. CC BY-NC-SA. '
        'Recursos gráficos originales incluidos localmente. Voz: depende del motor instalado.',
      ),
    ],
  );
}
