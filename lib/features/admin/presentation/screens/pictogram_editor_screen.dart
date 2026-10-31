import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/database/isar_repository.dart';
import '../../../../core/database/models/perfil_nino.dart';
import '../../../../shared/models/tablero.dart';
import '../../../../shared/models/pictograma.dart';
import '../../../arasaac_integration/data/arasaac_service.dart';

class PictogramEditorScreen extends StatefulWidget {
  final IsarRepository repository;
  final PerfilNino profile;
  final List<Tablero> boards;
  final Tablero initialBoard;
  final Pictograma? picture;
  const PictogramEditorScreen({
    super.key,
    required this.repository,
    required this.profile,
    required this.boards,
    required this.initialBoard,
    this.picture,
  });
  @override
  State<PictogramEditorScreen> createState() => _PictogramEditorScreenState();
}

class _PictogramEditorScreenState extends State<PictogramEditorScreen> {
  final _search = TextEditingController();
  late final TextEditingController _text;
  final _service = ArasaacService();
  List<ArasaacResult> _results = [];
  ArasaacResult? _selected;
  late int _parent;
  late bool _folder;
  late String _color;
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: widget.picture?.texto ?? '');
    _parent = widget.initialBoard.id;
    _folder = widget.picture?.abreTableroDestino.value != null;
    _color = widget.picture?.colorFondoHex ?? '#FFFFFF';
  }

  @override
  void dispose() {
    _search.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    if (_search.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final results = await _service.search(_search.text);
      if (mounted) {
        setState(() {
          _results = results;
          if (results.isEmpty) {
            _error = 'No se encontraron símbolos. Prueba otra palabra.';
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'No se pudo consultar ARASAAC. '
              'Revisa la conexión; el tablero guardado sigue disponible.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final text = _text.text.trim();
    if (text.isEmpty || (_selected == null && widget.picture == null)) {
      setState(() => _error = 'Escribe el mensaje y elige su símbolo.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final allowed = await widget.repository.obtenerTablerosDelPerfil(
        widget.profile,
      );
      if (!allowed.any((b) => b.id == _parent)) {
        throw StateError('Destino no disponible');
      }
      final path = _selected == null
          ? widget.picture!.rutaImagenLocal
          : await _service.descargarMultimedia(_selected!.id, text, false);
      if (path == null) throw StateError('Descarga no disponible');
      final parent = allowed.firstWhere((b) => b.id == _parent);
      final siblings = await widget.repository.obtenerPictogramasPorTablero(
        _parent,
      );
      await widget.repository.isar.writeTxn(() async {
        final picture = widget.picture ?? Pictograma();
        final originalParent =
            picture.tableroPadre.value?.id ?? widget.initialBoard.id;
        picture.texto = text;
        picture.rutaImagenLocal = path;
        if (widget.picture == null) picture.rutaAudioLocal = '';
        picture.colorFondoHex = _color;
        if (widget.picture == null || originalParent != _parent) {
          picture.posicionIndice =
              siblings.fold(
                -1,
                (n, p) => p.posicionIndice > n ? p.posicionIndice : n,
              ) +
              1;
        }
        await widget.repository.isar.pictogramas.put(picture);
        picture.tableroPadre.value = parent;
        await picture.tableroPadre.save();
        if (_folder && picture.abreTableroDestino.value == null) {
          final board = Tablero()
            ..nombre = text
            ..cantidadColumnas = parent.cantidadColumnas;
          await widget.repository.isar.tableros.put(board);
          picture.abreTableroDestino.value = board;
          await picture.abreTableroDestino.save();
        }
      });
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'No se pudo guardar. Revisa el recurso y reintenta.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          widget.picture == null ? 'Añadir pictograma' : 'Editar pictograma',
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              controller: _text,
              decoration: const InputDecoration(
                labelText: 'Mensaje y etiqueta',
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              initialValue: _parent,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Tablero de destino',
              ),
              items: widget.boards
                  .map(
                    (b) => DropdownMenuItem(value: b.id, child: Text(b.nombre)),
                  )
                  .toList(),
              onChanged: _busy
                  ? null
                  : (v) {
                      if (v != null) setState(() => _parent = v);
                    },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _color,
              decoration: const InputDecoration(
                labelText: 'Color conocido / categoría visual',
              ),
              items:
                  {
                        '#FFFFFF': 'Sin categoría',
                        '#FFF3B0': 'Personas',
                        '#B0F2B6': 'Acciones',
                        '#FFD1A9': 'Cosas',
                        '#A9DDF9': 'Descripciones',
                        if (![
                          '#FFFFFF',
                          '#FFF3B0',
                          '#B0F2B6',
                          '#FFD1A9',
                          '#A9DDF9',
                        ].contains(_color))
                          _color: 'Color actual',
                      }.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        ),
                      )
                      .toList(),
              onChanged: _busy
                  ? null
                  : (v) {
                      if (v != null) setState(() => _color = v);
                    },
            ),
            SwitchListTile(
              title: const Text('Abre una carpeta'),
              subtitle: Text(
                widget.picture?.abreTableroDestino.value != null
                    ? 'Se conserva el tablero enlazado.'
                    : 'Al tocarla se navega sin añadir su nombre al mensaje.',
              ),
              value: _folder,
              onChanged:
                  _busy || widget.picture?.abreTableroDestino.value != null
                  ? null
                  : (v) => setState(() => _folder = v),
            ),
            const Divider(height: 32),
            TextField(
              controller: _search,
              decoration: const InputDecoration(
                labelText: 'Buscar símbolo en ARASAAC',
              ),
              onSubmitted: _busy ? null : (_) => _find(),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : _find,
              icon: const Icon(Icons.search),
              label: const Text('Buscar y comparar símbolos'),
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Semantics(liveRegion: true, child: Text(_error!)),
              ),
            const SizedBox(height: 16),
            if (_selected != null || widget.picture != null) ...[
              const Text('Símbolo que se guardará'),
              const SizedBox(height: 8),
              SizedBox(
                height: 160,
                child: _selected != null
                    ? Image.network(
                        _selected!.imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) =>
                            const Text('No se pudo mostrar la vista previa.'),
                      )
                    : widget.picture!.rutaImagenLocal.isNotEmpty
                    ? Image.file(
                        File(widget.picture!.rutaImagenLocal),
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.image_not_supported_outlined),
                      )
                    : const Icon(Icons.image_not_supported_outlined),
              ),
            ],
            if (_results.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                '${_results.length} resultados. Elige el significado adecuado.',
              ),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, box) => Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: _results
                      .map(
                        (result) => SizedBox(
                          width: box.maxWidth < 400 ? 140 : 160,
                          child: OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => setState(() => _selected = result),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: _selected?.id == result.id
                                  ? const Color(0xFFE8EFE6)
                                  : Colors.white,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Column(
                                children: [
                                  Image.network(
                                    result.imageUrl,
                                    width: 90,
                                    height: 90,
                                    errorBuilder: (_, _, _) => const SizedBox(
                                      height: 90,
                                      child: Icon(
                                        Icons.image_not_supported_outlined,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    result.label,
                                    textAlign: TextAlign.center,
                                  ),
                                  if (_selected?.id == result.id)
                                    const Text('Elegido'),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _busy ? null : _save,
              icon: const Icon(Icons.check),
              label: const Text('Guardar pictograma'),
            ),
            const SizedBox(height: 12),
            const Text(
              'Pictogramas: Sergio Palao · ARASAAC · Gobierno de Aragón · CC BY-NC-SA.',
            ),
          ],
        ),
      ),
    ),
  );
}
