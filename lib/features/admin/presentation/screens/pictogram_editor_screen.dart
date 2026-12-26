import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/database/isar_repository.dart';
import '../../../../core/database/models/perfil_nino.dart';
import '../../../../core/media/custom_media.dart';
import '../../../../core/media/photo_picker.dart';
import '../../../../shared/models/family_voice.dart';
import '../../../../shared/models/tablero.dart';
import '../../../../shared/models/pictograma.dart';
import '../../../arasaac_integration/data/arasaac_service.dart';

class PictogramEditorScreen extends StatefulWidget {
  final IsarRepository repository;
  final PerfilNino profile;
  final List<Tablero> boards;
  final Tablero initialBoard;
  final Pictograma? picture;
  final PhotoPicker photos;
  final CustomMedia media;
  PictogramEditorScreen({
    super.key,
    required this.repository,
    required this.profile,
    required this.boards,
    required this.initialBoard,
    this.picture,
    this.photos = const DevicePhotoPicker(),
    CustomMedia? media,
  }) : media = media ?? CustomMedia(repository);
  @override
  State<PictogramEditorScreen> createState() => _PictogramEditorScreenState();
}

class _PictogramEditorScreenState extends State<PictogramEditorScreen> {
  final _search = TextEditingController();
  late final TextEditingController _text;
  final _service = ArasaacService();
  List<ArasaacResult> _results = [];
  ArasaacResult? _selected;

  /// Foto elegida, y la que quedó pendiente si Android cerró la app.
  Uint8List? _photo, _recovered;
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
    _recover();
  }

  Future<void> _recover() async {
    try {
      final photo = await widget.photos.recover();
      if (mounted) setState(() => _recovered = photo);
    } catch (_) {
      // Solo es una ayuda: siempre se puede tomar otra foto.
    }
  }

  void _usePhoto(Uint8List photo) => setState(() {
    _photo = photo;
    _recovered = null;
    _selected = null;
  });

  Future<void> _pick({required bool camera}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final photo = await widget.photos.pick(camera: camera);
      if (mounted && photo != null) _usePhoto(photo);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = camera
              ? 'No se pudo usar la cámara. Prueba a elegir una foto guardada.'
              : 'No se pudo abrir esa foto. Prueba con otra.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
    final previous = widget.picture?.rutaImagenLocal;
    if (text.isEmpty ||
        (_photo == null && _selected == null && previous == null)) {
      setState(
        () => _error = 'Escribe el mensaje y elige su símbolo o una foto.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    String? savedPhoto;
    try {
      final allowed = await widget.repository.obtenerTablerosDelPerfil(
        widget.profile,
      );
      if (!allowed.any((b) => b.id == _parent)) {
        throw StateError('Destino no disponible');
      }
      final path = _photo != null
          ? savedPhoto = await widget.media.savePhoto(_photo!)
          : _selected == null
          ? previous
          : await _service.descargarMultimedia(_selected!.id, text, false);
      if (path == null) throw StateError('Descarga no disponible');
      final parent = allowed.firstWhere((b) => b.id == _parent);
      final siblings = await widget.repository.obtenerPictogramasPorTablero(
        _parent,
      );
      // Isar lee estos enlaces al consultarlos y no lo permite dentro de la
      // transacción.
      final originalParent =
          widget.picture?.tableroPadre.value?.id ?? widget.initialBoard.id;
      final createsBoard =
          _folder && widget.picture?.abreTableroDestino.value == null;
      await widget.repository.isar.writeTxn(() async {
        final picture = widget.picture ?? Pictograma();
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
        if (createsBoard) {
          final board = Tablero()
            ..nombre = text
            ..cantidadColumnas = parent.cantidadColumnas;
          await widget.repository.isar.tableros.put(board);
          picture.abreTableroDestino.value = board;
          await picture.abreTableroDestino.save();
        }
      });
      if (previous != null && previous != path) {
        await widget.media.deleteUnused([previous]);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (previous != null) widget.picture!.rutaImagenLocal = previous;
      if (savedPhoto != null) await widget.media.deleteUnused([savedPhoto]);
      if (mounted) {
        setState(
          () => _error = 'No se pudo guardar. Revisa el recurso y reintenta.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _preview() {
    const missing = Icon(Icons.image_not_supported_outlined);
    if (_photo case final photo?) {
      return Image.memory(
        photo,
        fit: BoxFit.contain,
        semanticLabel: 'Foto que se guardará',
      );
    }
    if (_selected case final symbol?) {
      return Image.network(
        symbol.imageUrl,
        fit: BoxFit.contain,
        semanticLabel: 'Símbolo que se guardará',
        errorBuilder: (_, _, _) =>
            const Text('No se pudo mostrar la vista previa.'),
      );
    }
    final path = widget.picture!.rutaImagenLocal;
    return path.isEmpty
        ? missing
        : Image.file(
            File(path),
            fit: BoxFit.contain,
            semanticLabel: 'Imagen actual',
            errorBuilder: (_, _, _) => missing,
          );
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
              decoration: InputDecoration(
                labelText: 'Mensaje y etiqueta',
                helperText: widget.picture?.familyVoice == null
                    ? null
                    : 'Tiene una voz grabada. Si cambias el mensaje, grábala de nuevo.',
                helperMaxLines: 3,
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
            Text('Imagen', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (_photo != null ||
                    _selected != null ||
                    widget.picture != null)
                  SizedBox(width: 160, height: 160, child: _preview()),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pick(camera: true),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Tomar foto'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pick(camera: false),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Elegir foto'),
                ),
                if (_recovered case final photo?)
                  FilledButton.tonalIcon(
                    onPressed: _busy ? null : () => _usePhoto(photo),
                    icon: const Icon(Icons.restore),
                    label: const Text('Usar la foto que quedó sin guardar'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Un objeto de cerca y con fondo sencillo se reconoce mejor. '
              'La foto se guarda en la aplicación sin la ubicación.',
            ),
            const SizedBox(height: 16),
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
                                : () => setState(() {
                                    _selected = result;
                                    _photo = null;
                                  }),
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
