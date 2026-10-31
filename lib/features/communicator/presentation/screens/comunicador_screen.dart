import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/database/isar_repository.dart';
import '../../../../core/database/models/perfil_nino.dart';
import '../../../../core/security/security_service.dart';
import '../../../../core/security/admin_gate.dart';
import '../../../../core/security/board_lock.dart';
import '../../../../shared/models/pictograma.dart';
import '../../../onboarding/presentation/screens/seleccion_perfil_screen.dart';
import '../../../admin/presentation/screens/administrador_screen.dart';
import '../../application/comunicador_controller.dart';
import '../widgets/boton_pictograma.dart';
import '../widgets/barra_frase.dart';
import '../widgets/barra_apoyos.dart';

class ComunicadorScreen extends StatefulWidget {
  final IsarRepository isarRepository;
  final SecurityService securityService;
  final PerfilNino perfilNino;
  final ComunicadorController? controller;
  final BoardLockController? boardLock;
  const ComunicadorScreen({
    super.key,
    required this.isarRepository,
    required this.securityService,
    required this.perfilNino,
    this.controller,
    this.boardLock,
  });
  @override
  State<ComunicadorScreen> createState() => _ComunicadorScreenState();
}

class _ComunicadorScreenState extends State<ComunicadorScreen>
    with WidgetsBindingObserver {
  late final ComunicadorController _controller;
  late final Listenable _changes;
  late final BoardLockController _boardLock;
  bool _lockInitialized = false;
  bool _foreground = true, _refreshingLock = false;
  Timer? _lockWatch;
  bool _enteringAdmin = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller =
        widget.controller ??
        ComunicadorController(
          repository: widget.isarRepository,
          profile: widget.perfilNino,
        );
    _boardLock = widget.boardLock ?? BoardLockController();
    _changes = Listenable.merge([_controller, _controller.audio, _boardLock]);
    _controller.addListener(_onBoardLoaded);
    _lockWatch = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (!_foreground ||
          _enteringAdmin ||
          !_lockInitialized ||
          _refreshingLock) {
        return;
      }
      _refreshingLock = true;
      try {
        await _boardLock.refresh();
      } finally {
        _refreshingLock = false;
      }
    });
    if (widget.controller == null) unawaited(_controller.initialize());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onBoardLoaded();
    });
  }

  void _onBoardLoaded() {
    if (_lockInitialized || _controller.state.loading || _enteringAdmin) return;
    _lockInitialized = true;
    unawaited(
      _boardLock.enter(enabled: _controller.state.settings.lockOnBoard),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (state != AppLifecycleState.resumed) {
      unawaited(_controller.audio.detenerOracion());
    } else if (!_enteringAdmin) {
      unawaited(_boardLock.refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lockWatch?.cancel();
    _controller.removeListener(_onBoardLoaded);
    _boardLock.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openAdmin() async {
    if (_enteringAdmin) return;
    _enteringAdmin = true;
    await _controller.audio.detenerOracion();
    if (!mounted) {
      _enteringAdmin = false;
      return;
    }
    final valid = await requestAdminAccess(context, widget.securityService);
    if (!valid || !mounted) {
      _enteringAdmin = false;
      return;
    }
    bool changeProfile = false;
    await _boardLock.releaseForAdult();
    try {
      if (mounted) {
        changeProfile =
            await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) => AdministradorScreen(
                  isarRepository: widget.isarRepository,
                  perfilNino: widget.perfilNino,
                ),
              ),
            ) ??
            false;
      }
    } finally {
      if (mounted) {
        if (changeProfile && mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => SeleccionPerfilScreen(
                isarRepository: widget.isarRepository,
                securityService: widget.securityService,
              ),
            ),
            (_) => false,
          );
        } else {
          await _controller.initialize(keepBoard: true);
          if (mounted) {
            await _boardLock.enter(
              enabled: _controller.state.settings.lockOnBoard,
            );
          }
        }
      }
      _enteringAdmin = false;
    }
  }

  Widget _grid(double width, {bool shrinkWrap = false}) {
    final state = _controller.state;
    final landscape =
        MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;
    final available = math.max(1.0, width - 24);
    final requested = state.settings.legacyLayout
        ? (available / (140 + 12)).ceil()
        : landscape
        ? state.settings.landscapeColumns
        : state.settings.portraitColumns;
    // El mínimo táctil se respeta incluso con ventanas más estrechas.
    final columns = requested
        .clamp(1, math.max(1, (available / 64).floor()))
        .toInt();
    final cell = math.max(1.0, (available - 12 * (columns - 1)) / columns);
    final scale = MediaQuery.textScalerOf(
      context,
    ).scale(state.settings.labelSize);
    final longest = state.slots.whereType<Pictograma>().fold<int>(
      0,
      (n, p) => math.max(n, p.texto.length),
    );
    final lines = math.max(
      2,
      (longest * scale * .65 / math.max(1, cell - 20)).ceil(),
    );
    final height = math.max(150.0, cell * .70 + 44 + scale * 1.35 * lines);
    if (state.slots.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            state.loading
                ? 'Cargando tus pictogramas…'
                : 'Este tablero está vacío. Un adulto puede añadir pictogramas o elegir una plantilla.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20),
          ),
        ),
      );
    }
    return GridView.builder(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      key: PageStorageKey('board/${widget.perfilNino.id}/${state.board?.id}'),
      padding: const EdgeInsets.all(12),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: height,
      ),
      itemCount: state.slots.length,
      itemBuilder: (context, index) {
        final picture = state.slots[index];
        if (picture == null) {
          return const ExcludeSemantics(child: SizedBox.shrink());
        }
        return BotonPictograma(
          key: ValueKey(picture.id),
          pictograma: picture,
          settings: state.settings,
          enabled: !state.loading,
          onPictogramaTap: _controller.activate,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, _) {
      final state = _controller.state;
      final notice = state.error ?? _controller.audio.error;
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (state.canGoBack) {
            _controller.goBack();
          } else {
            _openAdmin();
          }
        },
        child: Scaffold(
          appBar: AppBar(
            leading: state.canGoBack
                ? IconButton(
                    tooltip: 'Volver al tablero anterior',
                    onPressed: state.loading ? null : _controller.goBack,
                    icon: const Icon(Icons.arrow_back),
                  )
                : null,
            title: Text(
              state.board?.nombre ?? 'Comunicador',
              style: const TextStyle(fontSize: 20),
            ),
            actions: [
              IconButton(
                tooltip: 'Ir al tablero de inicio',
                onPressed: state.loading ? null : _controller.goHome,
                icon: const Icon(Icons.home_outlined),
              ),
              IconButton(
                tooltip: 'Acceso de adulto',
                onPressed: _openAdmin,
                icon: const Icon(Icons.lock_outline),
              ),
              const SizedBox(width: 8),
            ],
          ),
          bottomNavigationBar: BarraApoyos(controller: _controller),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final notices = Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (state.loading)
                      const LinearProgressIndicator(
                        semanticsLabel: 'Cargando tablero',
                      ),
                    if (_boardLock.notice != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: Text(
                          _boardLock.notice!,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    if (notice != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              notice,
                              style: const TextStyle(color: Color(0xFF8D3029)),
                            ),
                            TextButton(
                              onPressed: _controller.retry,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      ),
                    if (state.resting)
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: Text(
                          'Descanso · puedes seguir comunicándote',
                          style: TextStyle(fontSize: 18),
                        ),
                      ),
                    if (state.quickMessage != null && state.phrase.isNotEmpty)
                      Semantics(
                        liveRegion: true,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            state.quickMessage!,
                            style: const TextStyle(fontSize: 20),
                          ),
                        ),
                      ),
                  ],
                );
                final phrase = BarraFrase(controller: _controller);
                if (constraints.maxHeight < 400 ||
                    MediaQuery.textScalerOf(context).scale(18) > 27) {
                  // En altura reducida toda la zona central se desplaza, los apoyos permanecen.
                  return SingleChildScrollView(
                    child: Column(
                      children: [
                        phrase,
                        notices,
                        _grid(constraints.maxWidth, shrinkWrap: true),
                      ],
                    ),
                  );
                }
                return Column(
                  children: [
                    phrase,
                    notices,
                    Expanded(child: _grid(constraints.maxWidth)),
                  ],
                );
              },
            ),
          ),
        ),
      );
    },
  );
}
