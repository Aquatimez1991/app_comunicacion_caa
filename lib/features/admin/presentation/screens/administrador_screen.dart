import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/database/isar_repository.dart';
import '../../../../core/database/models/perfil_nino.dart';
import '../../../../core/media/custom_media.dart';
import '../../../../core/preferences/profile_settings_store.dart';
import '../../../../core/security/security_service.dart';
import '../../../../shared/models/family_voice.dart';
import '../../../../shared/models/tablero.dart';
import '../../../../shared/models/pictograma.dart';
import '../../../communicator/application/board_order.dart';
import '../../../communicator/presentation/screens/comunicador_screen.dart';
import '../../../family_voice/family_voice_dialog.dart';
import '../../../my_day/data/day_store.dart';
import '../../../my_day/domain/day_agenda.dart';
import '../../../my_day/presentation/widgets/day_panel.dart';
import '../../../onboarding/presentation/screens/seleccion_perfil_screen.dart';
import '../../../backup/application/backup_service.dart';
import '../../../board_templates/presentation/template_library.dart';
import '../../application/profile_contents.dart';
import '../widgets/adult_safety_panel.dart';
import '../widgets/delete_profile_section.dart';
import '../widgets/profile_preferences_panel.dart';
import 'pictogram_editor_screen.dart';
import 'retired_folders_screen.dart';

class AdministradorScreen extends StatefulWidget {
  final IsarRepository isarRepository;
  final bool esPrimerInicio;

  /// El adulto venía de «Mi día».
  final bool abrirMiDia;
  final PerfilNino perfilNino;
  final ProfileContents? contents;
  const AdministradorScreen({
    super.key,
    required this.isarRepository,
    required this.perfilNino,
    this.esPrimerInicio = false,
    this.abrirMiDia = false,
    this.contents,
  });
  @override
  State<AdministradorScreen> createState() => _AdministradorScreenState();
}

class _AdministradorScreenState extends State<AdministradorScreen> {
  List<Tablero> _boards = [];
  Map<int, List<Pictograma>> _pictures = {};
  Map<int, List<int>> _orders = {};
  int? _selectedBoard;
  bool _loading = true, _busy = false;
  String? _error;
  late final _media = CustomMedia(widget.isarRepository);
  late final _contents =
      widget.contents ?? ProfileContents(widget.isarRepository);
  int _retired = 0;
  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    try {
      final boards = await widget.isarRepository.obtenerTablerosDelPerfil(
        widget.perfilNino,
      );
      final settings = await ProfileSettingsStore.instance.load(
        widget.perfilNino.id,
      );
      final pictures = <int, List<Pictograma>>{};
      final orders = {...settings.boardOrders};
      for (final board in boards) {
        final items = await widget.isarRepository.obtenerPictogramasPorTablero(
          board.id,
        );
        pictures[board.id] = items;
        orders[board.id] = preserveBoardOrder(
          items,
          orders[board.id],
          legacy: settings.legacyLayout,
        );
      }
      await ProfileSettingsStore.instance.save(
        widget.perfilNino.id,
        settings.copyWith(boardOrders: orders),
      );
      final retired = await _countRetired();
      if (!mounted) return;
      setState(() {
        _retired = retired;
        _boards = boards;
        _pictures = pictures;
        _orders = orders;
        _loading = false;
        _error = null;
        if (!boards.any((b) => b.id == _selectedBoard)) {
          _selectedBoard = boards.isEmpty ? null : boards.first.id;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'No se pudo recuperar el tablero de este perfil.';
        });
      }
    }
  }

  Future<int> _countRetired() async {
    try {
      return (await _contents.retiredFolders(widget.perfilNino)).length;
    } catch (_) {
      // No saberlo no impide editar el tablero.
      return 0;
    }
  }

  Future<void> _openRetired() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => RetiredFoldersScreen(
          profile: widget.perfilNino,
          contents: _contents,
        ),
      ),
    );
    await _reload();
  }

  void _profileDeleted() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Se borró el perfil de ${widget.perfilNino.nombre}.'),
      ),
    );
    _changeProfile();
  }

  void _changeProfile() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context, true);
      return;
    }
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => SeleccionPerfilScreen(
          isarRepository: widget.isarRepository,
          securityService: SecurityService(),
        ),
      ),
      (_) => false,
    );
  }

  Future<void> _edit([Pictograma? picture]) async {
    if (_selectedBoard == null) return;
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PictogramEditorScreen(
          repository: widget.isarRepository,
          profile: widget.perfilNino,
          boards: _boards,
          initialBoard: _boards.firstWhere((b) => b.id == _selectedBoard),
          picture: picture,
        ),
      ),
    );
    if (changed == true) await _reload();
  }

  Future<void> _voice(Pictograma picture) async {
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => FamilyVoiceDialog(
        text: picture.texto,
        current: picture.familyVoice,
        onSave: (take) => _media.setVoice(picture, take),
      ),
    );
    if (changed == true) await _reload();
  }

  Future<DayAgenda> _agenda() async {
    try {
      return await DayStore.instance.load(widget.perfilNino.id);
    } catch (_) {
      // «Mi día» ilegible no impide ordenar el tablero.
      return const DayAgenda();
    }
  }

  /// Las casillas de [folder] y de las carpetas que tiene dentro.
  List<Pictograma> _inside(Pictograma folder) {
    final result = <Pictograma>[], seen = <int>{};
    void visit(Pictograma picture) {
      final board = picture.abreTableroDestino.value;
      if (board == null || !seen.add(board.id)) return;
      for (final inner in _pictures[board.id] ?? const <Pictograma>[]) {
        result.add(inner);
        visit(inner);
      }
    }

    visit(folder);
    return result;
  }

  Future<void> _retireFolder(Pictograma picture) async {
    final agenda = await _agenda();
    final inside = _inside(picture);
    final inDay = inside.any((p) => agenda.uses(p.id));
    if (!mounted) return;
    final what = switch (inside.length) {
      0 => 'La carpeta dejará',
      1 => 'La carpeta y la casilla que tiene dentro dejarán',
      final n => 'La carpeta y las $n casillas que tiene dentro dejarán',
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text('Retirar la carpeta ${picture.texto}'),
        content: Text(
          '$what de verse en el tablero. '
          'No se borra nada: podrás recuperarla en «Carpetas retiradas». '
          'Su espacio quedará reservado para no desplazar las demás casillas.'
          '${inDay ? ' En «Mi día», las actividades que usan sus pictogramas seguirán, sin su foto ni su voz hasta que la recuperes.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Conservar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Retirar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await _contents.retire(widget.perfilNino, picture);
      await _reload();
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo retirar la carpeta.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Pictograma picture) async {
    if (picture.abreTableroDestino.value != null) return _retireFolder(picture);
    final agenda = await _agenda();
    final inDay = agenda.uses(picture.id);
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Retirar ${picture.texto}'),
        content: Text(
          'Su espacio quedará reservado para no desplazar las demás casillas. '
          'Si tiene una foto tuya o una voz grabada, se borrarán.'
          '${inDay ? ' También está en «Mi día»: allí seguirá la actividad, sin esa foto ni esa voz.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Conservar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Retirar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      if (inDay) {
        await DayStore.instance.save(
          widget.perfilNino.id,
          agenda.detach(picture.id, picture.texto),
        );
      }
      await widget.isarRepository.eliminarPictograma(picture.id);
      await _media.deleteUnused([
        picture.rutaImagenLocal,
        picture.rutaAudioLocal,
      ]);
      await _reload();
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo retirar el pictograma.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _move(int index, int delta) async {
    final id = _selectedBoard;
    if (id == null) return;
    final next = [..._orders[id]!];
    final target = index + delta;
    if (target < 0 || target >= next.length) return;
    setState(() => _busy = true);
    try {
      final value = next[index];
      next[index] = next[target];
      next[target] = value;
      final settings = await ProfileSettingsStore.instance.load(
        widget.perfilNino.id,
      );
      await ProfileSettingsStore.instance.save(
        widget.perfilNino.id,
        settings.copyWith(boardOrders: {...settings.boardOrders, id: next}),
      );
      if (mounted) setState(() => _orders[id] = next);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo guardar el nuevo orden.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _return() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ComunicadorScreen(
          isarRepository: widget.isarRepository,
          securityService: SecurityService(),
          perfilNino: widget.perfilNino,
        ),
      ),
    );
  }

  Widget _boardPanel() {
    final list = _selectedBoard == null
        ? <Pictograma>[]
        : _pictures[_selectedBoard] ?? [];
    final byId = {for (final p in list) p.id: p};
    final order = _orders[_selectedBoard] ?? [];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'El tablero de ${widget.perfilNino.nombre}',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        const Text(
          'Edita sus símbolos conocidos o añade otros. Las plantillas están en la siguiente pestaña. '
          'Mover una casilla cambia su ubicación de forma explícita.',
        ),
        const SizedBox(height: 20),
        if (_boards.isNotEmpty)
          DropdownButtonFormField<int>(
            key: ValueKey(_selectedBoard),
            initialValue: _selectedBoard,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Tablero que quieres editar',
            ),
            items: _boards
                .map(
                  (b) => DropdownMenuItem(value: b.id, child: Text(b.nombre)),
                )
                .toList(),
            onChanged: _busy ? null : (v) => setState(() => _selectedBoard = v),
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: _busy || _selectedBoard == null ? null : () => _edit(),
              icon: const Icon(Icons.add),
              label: const Text('Añadir pictograma o carpeta'),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : _return,
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('Usar comunicador'),
            ),
            if (_retired > 0)
              OutlinedButton.icon(
                onPressed: _busy ? null : _openRetired,
                icon: const Icon(Icons.restore),
                label: Text('Carpetas retiradas ($_retired)'),
              ),
          ],
        ),
        const SizedBox(height: 20),
        if (order.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Este tablero está listo para personalizar. Puedes empezar con una plantilla o añadir sus propios pictogramas.',
              style: TextStyle(fontSize: 18),
            ),
          ),
        for (int index = 0; index < order.length; index++)
          if (byId[order[index]] case final picture?)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 64,
                          height: 64,
                          child: picture.rutaImagenLocal.isEmpty
                              ? const Icon(Icons.image_not_supported_outlined)
                              : Image.file(
                                  File(picture.rutaImagenLocal),
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.image_not_supported_outlined,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${index + 1}. ${picture.texto}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (picture.abreTableroDestino.value != null)
                          const Icon(Icons.folder_open_outlined),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        TextButton.icon(
                          onPressed: _busy ? null : () => _edit(picture),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Editar'),
                        ),
                        if (picture.abreTableroDestino.value == null)
                          TextButton.icon(
                            onPressed: _busy ? null : () => _voice(picture),
                            icon: Icon(
                              picture.familyVoice == null
                                  ? Icons.mic_none
                                  : Icons.mic,
                            ),
                            label: Text(
                              picture.familyVoice == null
                                  ? 'Grabar voz'
                                  : 'Voz grabada',
                            ),
                          ),
                        IconButton(
                          tooltip: 'Mover ${picture.texto} antes',
                          onPressed: _busy || index == 0
                              ? null
                              : () => _move(index, -1),
                          icon: const Icon(Icons.arrow_upward),
                        ),
                        IconButton(
                          tooltip: 'Mover ${picture.texto} después',
                          onPressed: _busy || index == order.length - 1
                              ? null
                              : () => _move(index, 1),
                          icon: const Icon(Icons.arrow_downward),
                        ),
                        TextButton.icon(
                          onPressed: _busy ? null : () => _delete(picture),
                          icon: const Icon(Icons.remove_circle_outline),
                          label: const Text('Retirar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text('${index + 1}. Espacio reservado'),
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 5,
    initialIndex: widget.esPrimerInicio
        ? 1
        : widget.abrirMiDia
        ? 2
        : 0,
    child: PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Configuración de adulto'),
          leading: IconButton(
            tooltip: 'Volver al comunicador',
            onPressed: _busy ? null : _return,
            icon: const Icon(Icons.arrow_back),
          ),
          actions: [
            IconButton(
              tooltip: 'Cambiar perfil',
              onPressed: _busy ? null : _changeProfile,
              icon: const Icon(Icons.people_outline),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(60),
            child: IgnorePointer(
              ignoring: _busy,
              child: const TabBar(
                isScrollable: true,
                tabs: [
                  Tab(text: 'Tablero', icon: Icon(Icons.grid_view_outlined)),
                  Tab(
                    text: 'Plantillas',
                    icon: Icon(Icons.auto_stories_outlined),
                  ),
                  Tab(
                    text: 'Mi día',
                    icon: Icon(Icons.calendar_today_outlined),
                  ),
                  Tab(text: 'Preferencias', icon: Icon(Icons.tune)),
                  Tab(text: 'Copia y PIN', icon: Icon(Icons.shield_outlined)),
                ],
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(_error!),
                            TextButton(
                              onPressed: _reload,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: TabBarView(
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          _boardPanel(),
                          TemplateLibrary(
                            repository: widget.isarRepository,
                            profile: widget.perfilNino,
                            onInstalled: _reload,
                            onBusyChanged: (busy) {
                              if (mounted) setState(() => _busy = busy);
                            },
                          ),
                          DayPanel(
                            profile: widget.perfilNino,
                            pictures: [
                              for (final board in _boards)
                                ...?_pictures[board.id],
                            ],
                          ),
                          ProfilePreferencesPanel(
                            profile: widget.perfilNino,
                            preview:
                                (_pictures[widget
                                            .perfilNino
                                            .tableroPrincipalId] ??
                                        [])
                                    .firstOrNull,
                          ),
                          AdultSafetyPanel(
                            backup: BackupService(widget.isarRepository),
                            security: SecurityService(),
                            onBusyChanged: (busy) {
                              if (mounted) setState(() => _busy = busy);
                            },
                            footer: (enabled) => DeleteProfileSection(
                              profile: widget.perfilNino,
                              contents: _contents,
                              backup: BackupService(widget.isarRepository),
                              security: SecurityService(),
                              enabled: enabled,
                              onDeleted: _profileDeleted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    ),
  );
}
