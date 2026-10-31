import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kiosk_mode/kiosk_mode.dart';
import '../../../../core/database/isar_repository.dart';
import '../../../../core/security/security_service.dart';
import '../../../../core/audio/audio_service.dart';
import '../../../../shared/models/tablero.dart';
import '../../../../shared/models/pictograma.dart';
import '../../../../core/database/models/perfil_nino.dart';
import '../widgets/boton_pictograma.dart';
import '../../../admin/presentation/screens/administrador_screen.dart';
import '../../../../core/utils/logger.dart';

class ComunicadorScreen extends StatefulWidget {
  final IsarRepository isarRepository;
  final SecurityService securityService;
  final PerfilNino perfilNino;

  const ComunicadorScreen({
    super.key, 
    required this.isarRepository,
    required this.securityService,
    required this.perfilNino,
  });

  @override
  State<ComunicadorScreen> createState() => _ComunicadorScreenState();
}

class _ComunicadorScreenState extends State<ComunicadorScreen> {
  Tablero? tableroActual;
  List<Pictograma> pictogramas = [];
  bool isLoading = true;
  Timer? _longPressTimer;

  // Estado de la Cinta Constructora de Oraciones
  List<Pictograma> oracionActual = [];
  final AudioService _audioService = AudioService();

  @override
  void initState() {
    super.initState();
    _cargarTableroPrincipal();
  }
  
  @override
  void dispose() {
    _longPressTimer?.cancel();
    super.dispose();
  }

  Future<void> _cargarTableroPrincipal() async {
    setState(() => isLoading = true);
    
    final idTablero = widget.perfilNino.tableroPrincipalId;
    if (idTablero != -1) {
      final tablero = await widget.isarRepository.isar.tableros.get(idTablero);
      if (tablero != null) {
        await _cargarDatosTablero(tablero);
        return;
      }
    }
    
    // Fallback por seguridad
    final tablero = await widget.isarRepository.obtenerTableroPrincipal();
    await _cargarDatosTablero(tablero);
  }

  int _obtenerPrioridadGramatical(String hexColor) {
    switch (hexColor.toUpperCase()) {
      case '#FFF3B0': return 1; // Personas (Amarillo)
      case '#B0F2B6': return 2; // Verbos (Verde)
      case '#FFD1A9': return 3; // Sustantivos (Naranja)
      case '#A9DDF9': return 4; // Adjetivos (Azul)
      default: return 5;        // Otros (Blanco)
    }
  }

  Future<void> _cargarDatosTablero(Tablero tablero) async {
    final pics = await widget.isarRepository.obtenerPictogramasPorTablero(tablero.id);
    
    // Ordenamiento Gramatical Visual (Clave Fitzgerald)
    pics.sort((a, b) {
      final pA = _obtenerPrioridadGramatical(a.colorFondoHex ?? '');
      final pB = _obtenerPrioridadGramatical(b.colorFondoHex ?? '');
      return pA.compareTo(pB);
    });

    setState(() {
      tableroActual = tablero;
      pictogramas = pics;
      isLoading = false;
    });
  }

  void _navegarHaciaTablero(Tablero destino) {
    _cargarDatosTablero(destino);
  }

  void _volverAlPrincipal() {
    _cargarTableroPrincipal();
  }

  // --- LÓGICA DE LA CINTA DE ORACIONES ---

  void _agregarAOracion(Pictograma pic) {
    setState(() {
      oracionActual.add(pic);
    });
    // Reproducimos la palabra individualmente al añadirla
    AudioService().playAudioFisico(pic.rutaAudioLocal, textoTTS: pic.texto);
  }

  void _reproducirOracion() {
    if (oracionActual.isEmpty) return;
    final palabras = oracionActual.map((p) => p.texto).toList();
    AudioService().reproducirOracion(palabras);
  }

  void _borrarUltimo() {
    if (oracionActual.isNotEmpty) {
      setState(() {
        oracionActual.removeLast();
      });
    }
  }

  void _borrarTodo() {
    setState(() {
      oracionActual.clear();
    });
    _audioService.detenerOracion();
  }

  // --- LÓGICA DE SEGURIDAD ---

  void _mostrarDialogoPin() {
    final TextEditingController pinController = TextEditingController();
    bool isVerifying = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Administración',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: pinController,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Ingrese el PIN de seguridad',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.lock),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: isVerifying ? null : () => Navigator.of(context).pop(),
                          child: const Text('Cancelar'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: isVerifying ? null : () async {
                            setStateDialog(() => isVerifying = true);
                            final isCorrect = await widget.securityService.verifyPin(pinController.text.trim());
                            
                            if (isCorrect) {
                              if (context.mounted) Navigator.of(context).pop();
                              _desbloquearYEntrarAdmin();
                            } else {
                              setStateDialog(() => isVerifying = false);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('PIN Incorrecto', style: TextStyle(fontWeight: FontWeight.bold)), backgroundColor: Colors.red),
                                );
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, foregroundColor: Colors.white),
                          child: isVerifying 
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text('Desbloquear'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

  Future<void> _desbloquearYEntrarAdmin() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    try {
      await stopKioskMode();
    } catch (e) {
      AppLogger.error("Error al detener Kiosk Mode", e);
    }

    if (mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => AdministradorScreen(
            isarRepository: widget.isarRepository,
            perfilNino: widget.perfilNino,
          ),
        ),
      );

      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      try {
        await startKioskMode();
      } catch (e) {
        AppLogger.error("Error al iniciar Kiosk Mode", e);
      }
      _cargarTableroPrincipal();
    }
  }

  // --- WIDGET DE LA CINTA DE ORACIONES ---
  
  Widget _buildSentenceBar() {
    return Container(
      height: 120, // Altura fija para la cinta
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: Row(
        children: [
          // Botón Play
          InkWell(
            onTap: _reproducirOracion,
            child: Container(
              width: 80,
              color: Colors.green[100],
              child: const Center(
                child: Icon(Icons.play_arrow, size: 50, color: Colors.green),
              ),
            ),
          ),
          
          // Cinta horizontal deslizable
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
              itemCount: oracionActual.length,
              itemBuilder: (context, index) {
                final pic = oracionActual[index];
                return _buildMiniPictograma(pic);
              },
            ),
          ),
          
          // Controles de borrado
          Column(
            children: [
              Expanded(
                child: InkWell(
                  onTap: _borrarUltimo,
                  child: Container(
                    width: 80,
                    color: Colors.orange[100],
                    child: const Icon(Icons.backspace, color: Colors.deepOrange),
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: _borrarTodo,
                  child: Container(
                    width: 80,
                    color: Colors.red[100],
                    child: const Icon(Icons.delete_forever, color: Colors.red),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniPictograma(Pictograma pic) {
    return Container(
      width: 90,
      margin: const EdgeInsets.only(right: 8.0),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        border: Border.all(color: Colors.grey[300]!, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: pic.rutaImagenLocal.isNotEmpty
                  ? Image.file(File(pic.rutaImagenLocal), fit: BoxFit.contain, cacheWidth: 100)
                  : const Icon(Icons.image, color: Colors.grey),
            ),
          ),
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 2.0),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                pic.texto.toUpperCase(),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading || tableroActual == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Colors.blueAccent)),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[200],
      appBar: tableroActual!.id != widget.perfilNino.tableroPrincipalId
          ? AppBar(
              title: Text(tableroActual!.nombre, style: const TextStyle(fontWeight: FontWeight.bold)),
              backgroundColor: Colors.white,
              foregroundColor: Colors.black87,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.home, size: 30),
                onPressed: _volverAlPrincipal,
              ),
            )
          : null,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                // 1. La Cinta Constructora de Oraciones
                _buildSentenceBar(),
                
                // 2. El Teclado de Pictogramas
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: GridView.builder(
                      itemCount: pictogramas.length,
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 140.0,
                        crossAxisSpacing: 12.0,
                        mainAxisSpacing: 12.0,
                        childAspectRatio: 1.0,
                      ),
                      itemBuilder: (context, index) {
                        final pic = pictogramas[index];
                        return BotonPictograma(
                          pictograma: pic,
                          onPictogramaTap: _agregarAOracion,
                          onTableroDestino: _navegarHaciaTablero,
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Botón oculto pegado a la esquina inferior derecha
          Positioned(
            bottom: 0,
            right: 0,
            child: _BotonSecretoAdmin(
              onUnlock: _mostrarDialogoPin,
            ),
          ),
        ],
      ),
    );
  }
}

class _BotonSecretoAdmin extends StatefulWidget {
  final VoidCallback onUnlock;
  
  const _BotonSecretoAdmin({required this.onUnlock});

  @override
  State<_BotonSecretoAdmin> createState() => _BotonSecretoAdminState();
}

class _BotonSecretoAdminState extends State<_BotonSecretoAdmin> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this, 
      duration: const Duration(seconds: 3)
    )..addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onUnlock();
        _controller.reset();
      }
    });
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) => _controller.reverse(),
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Container(
            width: 50,
            height: 50,
            color: Colors.transparent, // Completamente invisible, pero táctil
            alignment: Alignment.bottomRight, // Pegado a la esquina
            padding: const EdgeInsets.only(bottom: 8, right: 8), // Pequeño margen interno para que no corte el icono
            child: Opacity(
              opacity: _controller.value, // Aparece mágicamente al dejar presionado
              child: Transform.rotate(
                angle: _controller.value * 2 * 3.14159, // Gira mientras aparece
                child: const Icon(
                  Icons.settings,
                  color: Colors.blueGrey,
                  size: 22, // Más pequeño y discreto
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
