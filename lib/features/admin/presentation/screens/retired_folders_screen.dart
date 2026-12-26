import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/database/models/perfil_nino.dart';
import '../../application/profile_contents.dart';

/// Carpetas que se quitaron del tablero y todavía se pueden recuperar.
class RetiredFoldersScreen extends StatefulWidget {
  final PerfilNino profile;
  final ProfileContents contents;
  const RetiredFoldersScreen({
    super.key,
    required this.profile,
    required this.contents,
  });
  @override
  State<RetiredFoldersScreen> createState() => _RetiredFoldersScreenState();
}

class _RetiredFoldersScreenState extends State<RetiredFoldersScreen> {
  List<RetiredFolderContents>? _folders;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final folders = await widget.contents.retiredFolders(widget.profile);
      if (mounted) setState(() => _folders = folders);
    } catch (_) {
      if (mounted) {
        setState(() {
          _folders ??= const [];
          _message = 'No se pudieron consultar las carpetas retiradas.';
        });
      }
    }
  }

  /// [action] devuelve lo que hay que contarle al adulto.
  Future<void> _run(Future<String> Function() action, String failure) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    String message;
    try {
      message = await action();
    } catch (_) {
      message = failure;
    }
    await _load();
    if (mounted) {
      setState(() {
        _busy = false;
        _message = message;
      });
    }
  }

  Future<void> _recover(RetiredFolderContents item) {
    final folder = item.folder, name = folder.board.nombre;
    return _run(() async {
      final target = await widget.contents.recover(widget.profile, folder);
      return folder.home != null
          ? '«$name» está otra vez en su sitio, en ${target.nombre}.'
          : '«$name» está al final de ${target.nombre}.';
    }, 'No se pudo recuperar «$name». Sigue guardada aquí.');
  }

  Future<void> _delete(RetiredFolderContents item) async {
    final name = item.folder.board.nombre;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text('Borrar «$name» para siempre'),
        content: Text(
          'Se borrarán ${_tiles(item.pictures)}, con sus fotos y sus voces grabadas. '
          'No se puede deshacer, y las copias de seguridad no incluyen las carpetas retiradas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Conservar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Borrar para siempre'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() async {
      await widget.contents.deleteFolder(widget.profile, item.folder);
      return '«$name» se borró.';
    }, 'No se pudo borrar «$name». Sigue guardada aquí.');
  }

  static String _tiles(int count) =>
      count == 1 ? '1 casilla' : '$count casillas';

  String _describe(RetiredFolderContents item) {
    if (item.words.isEmpty) return 'Está vacía.';
    final more = item.pictures > item.words.length ? '…' : '';
    return '${_tiles(item.pictures)}: ${item.words.join(', ')}$more';
  }

  String _place(RetiredFolderContents item) {
    final folder = item.folder;
    if (folder.home case final home?) {
      return 'Volverá a su sitio, en ${home.nombre}.';
    }
    return [
      if (folder.owner == null) 'No se sabe de qué perfil era.',
      if (folder.picture == null)
        'Se retiró con una versión anterior, que no guardaba su imagen ni su sitio. '
            'Volverá al final del tablero principal; puedes cambiar su imagen en Editar.'
      else
        'Su tablero ya no está en uso. Volverá al final del tablero principal.',
    ].join(' ');
  }

  Widget _card(RetiredFolderContents item) {
    final path = item.folder.picture?.rutaImagenLocal ?? '';
    const missing = Icon(Icons.folder_outlined, size: 48);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 64,
                  height: 64,
                  child: path.isEmpty
                      ? missing
                      : Image.file(
                          File(path),
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) => missing,
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.folder.board.nombre,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(_describe(item)),
                      const SizedBox(height: 4),
                      Text(_place(item)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton.icon(
                  onPressed: _busy ? null : () => _recover(item),
                  icon: const Icon(Icons.restore),
                  label: const Text('Recuperar'),
                ),
                TextButton.icon(
                  onPressed: _busy ? null : () => _delete(item),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Borrar para siempre'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Carpetas retiradas')),
      body: SafeArea(
        child: _folders == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'Al recuperar una carpeta vuelve con todo lo que tenía dentro. '
                    'Las demás casillas no se mueven.',
                  ),
                  const SizedBox(height: 16),
                  if (_message != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _message!,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                  if (_folders!.isEmpty)
                    const Text(
                      'No hay carpetas retiradas.',
                      style: TextStyle(fontSize: 18),
                    ),
                  for (final item in _folders!) _card(item),
                ],
              ),
      ),
    ),
  );
}
