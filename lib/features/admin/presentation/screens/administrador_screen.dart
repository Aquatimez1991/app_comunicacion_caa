import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/database/isar_repository.dart';
import '../../../../core/database/models/config_app.dart';
import '../../../../shared/models/pictograma.dart';
import '../../../../shared/models/tablero.dart';
import '../../../../core/database/models/perfil_nino.dart';
import '../../../../core/security/security_service.dart';
import '../../../communicator/presentation/screens/comunicador_screen.dart';
import '../../../onboarding/presentation/screens/seleccion_perfil_screen.dart';
import '../../../arasaac_integration/data/arasaac_service.dart';

class AdministradorScreen extends StatefulWidget {
  final IsarRepository isarRepository;
  final bool esPrimerInicio;
  final PerfilNino perfilNino;

  const AdministradorScreen({
    super.key, 
    required this.isarRepository, 
    required this.perfilNino,
    this.esPrimerInicio = false,
  });

  @override
  State<AdministradorScreen> createState() => _AdministradorScreenState();
}

class _AdministradorScreenState extends State<AdministradorScreen> {
  final TextEditingController _palabraController = TextEditingController();
  final ArasaacService _arasaacService = ArasaacService();
  
  bool _isLoading = false;
  int? _previewId;
  String _previewPalabra = '';
  String _selectedColorHex = '#FFFFFF';
  
  List<Map<String, dynamic>> _sugerencias = [];
  String _progresoGeneracion = '';
  
  List<Pictograma> _pictogramasGuardados = [];
  ConfigApp? _configApp;

  List<Tablero> _tablerosDisponibles = [];
  int? _tableroSeleccionadoId;
  bool _crearComoCarpeta = false;

  // Paleta de colores de la Clave Fitzgerald
  final List<Map<String, String>> _coloresGramaticales = [
    {'nombre': 'Personas/Pronombres', 'hex': '#FFF3B0'}, // Amarillo pastel
    {'nombre': 'Verbos/Acciones', 'hex': '#B0F2B6'},    // Verde pastel
    {'nombre': 'Sustantivos/Cosas', 'hex': '#FFD1A9'},  // Naranja pastel
    {'nombre': 'Adjetivos', 'hex': '#A9DDF9'},          // Azul pastel
    {'nombre': 'Social/Misceláneo', 'hex': '#FFFFFF'},  // Blanco
  ];

  @override
  void initState() {
    super.initState();
    _cargarConfiguracion();
    _cargarPictogramas();
  }

  Future<void> _cargarPictogramas() async {
    final idTablero = widget.perfilNino.tableroPrincipalId;
    if (idTablero != -1) {
      final tableroRoot = await widget.isarRepository.isar.tableros.get(idTablero);
      final actuales = await widget.isarRepository.obtenerPictogramasPorTablero(idTablero);
      
      final carpetas = <Tablero>[];
      if (tableroRoot != null) carpetas.add(tableroRoot);
      
      for (var pic in actuales) {
        if (pic.abreTableroDestino.value != null) {
          carpetas.add(pic.abreTableroDestino.value!);
        }
      }

      if (mounted) {
        setState(() {
          _pictogramasGuardados = actuales;
          _tablerosDisponibles = carpetas;
          if (_tableroSeleccionadoId == null || !carpetas.any((t) => t.id == _tableroSeleccionadoId)) {
            _tableroSeleccionadoId = tableroRoot?.id;
          }
        });
      }
    }
  }

  Future<void> _cargarConfiguracion() async {
    final config = await widget.isarRepository.obtenerConfigApp();
    if (mounted) {
      setState(() {
        _configApp = config;
        if (widget.esPrimerInicio) {
          _sugerencias = [
            {'palabra': 'Yo', 'check': true, 'hex': '#FFF3B0'},
            {'palabra': 'Quiero', 'check': true, 'hex': '#B0F2B6'},
            {'palabra': 'No quiero', 'check': true, 'hex': '#B0F2B6'},
            {'palabra': 'Ayuda', 'check': true, 'hex': '#FFFFFF'},
            {'palabra': 'Agua', 'check': true, 'hex': '#FFD1A9'},
            {'palabra': 'Baño', 'check': true, 'hex': '#FFD1A9'},
            if (widget.perfilNino.comidaFavorita?.isNotEmpty == true)
              {'palabra': widget.perfilNino.comidaFavorita!, 'check': true, 'hex': '#FFD1A9'},
            if (widget.perfilNino.actividadFavorita?.isNotEmpty == true)
              {'palabra': widget.perfilNino.actividadFavorita!, 'check': true, 'hex': '#FFD1A9'},
          ];
        }
      });
    }
  }

  @override
  void dispose() {
    _palabraController.dispose();
    super.dispose();
  }

  Future<void> _buscarPalabra() async {
    final palabra = _palabraController.text.trim();
    if (palabra.isEmpty) {
      _mostrarMensaje('Por favor, ingresa una palabra para buscar.');
      return;
    }

    setState(() {
      _isLoading = true;
      _previewId = null;
    });

    try {
      final idPictograma = await _arasaacService.buscarIdPalabra(palabra);
      
      if (idPictograma != null) {
        setState(() {
          _previewId = idPictograma;
          _previewPalabra = palabra;
        });
      } else {
        _mostrarMensaje('No se encontró el pictograma para "$palabra".');
      }
    } catch (e) {
      _mostrarMensaje('Error de red: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _autogenerarTablero() async {
    setState(() {
      _isLoading = true;
      _progresoGeneracion = 'Iniciando magia...';
    });
    
    try {
      final idTablero = widget.perfilNino.tableroPrincipalId;
      if (idTablero == -1) throw Exception("Perfil sin tablero asignado");
      final tablero = await widget.isarRepository.isar.tableros.get(idTablero);
      if (tablero == null) throw Exception("Tablero no encontrado");

      final actuales = await widget.isarRepository.obtenerPictogramasPorTablero(idTablero);
      int posicionIndice = actuales.length;

      int generados = 0;
      final total = _sugerencias.where((s) => s['check'] == true).length;
      
      for (var sug in _sugerencias) {
        if (sug['check'] == true) {
          final palabra = sug['palabra'] as String;
          setState(() => _progresoGeneracion = 'Buscando "$palabra"... ($generados/$total)');
          
          final idArasaac = await _arasaacService.buscarIdPalabra(palabra);
          if (idArasaac != null) {
            final rutaImagen = await _arasaacService.descargarMultimedia(idArasaac, palabra, false);
            final rutaAudio = await _arasaacService.descargarMultimedia(idArasaac, palabra, true);
            
            if (rutaImagen != null) {
              await widget.isarRepository.guardarNuevoPictograma(
                tableroPadre: tablero,
                texto: palabra,
                rutaImagenLocal: rutaImagen,
                rutaAudioLocal: rutaAudio ?? '',
                posicionIndice: posicionIndice,
                colorFondoHex: sug['hex'] as String,
              );
              posicionIndice++;
              generados++;
            }
          }
        }
      }
      
      _mostrarMensaje('¡Se han generado $generados pictogramas correctamente!', esExito: true);
      
      if (mounted) {
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => ComunicadorScreen(
                isarRepository: widget.isarRepository,
                securityService: SecurityService(),
                perfilNino: widget.perfilNino,
              ),
            ),
          );
        }
      }

    } catch(e) {
      _mostrarMensaje('Error generando tablero: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _progresoGeneracion = '';
        });
      }
    }
  }

  Future<void> _autogenerarTableroRecomendado() async {
    setState(() {
      _isLoading = true;
      _progresoGeneracion = 'Iniciando generación recomendada...';
    });
    
    try {
      final idTablero = widget.perfilNino.tableroPrincipalId;
      if (idTablero == -1) throw Exception("Perfil sin tablero asignado");
      final tablero = await widget.isarRepository.isar.tableros.get(idTablero);
      if (tablero == null) throw Exception("Tablero no encontrado");

      final actuales = await widget.isarRepository.obtenerPictogramasPorTablero(idTablero);
      int posicionIndice = actuales.length;

      // Estructura base
      final estructura = [
        {'palabra': 'Yo', 'hex': '#FFF3B0', 'carpeta': null},
        {'palabra': 'Tú', 'hex': '#FFF3B0', 'carpeta': null},
        {'palabra': 'Él', 'hex': '#FFF3B0', 'carpeta': null},
        {'palabra': 'Querer', 'hex': '#B0F2B6', 'carpeta': null},
        {'palabra': 'Tener', 'hex': '#B0F2B6', 'carpeta': null},
        {'palabra': 'Ir', 'hex': '#B0F2B6', 'carpeta': null},
        {'palabra': 'Ayuda', 'hex': '#FFD1A9', 'carpeta': null},
        {'palabra': 'Sí', 'hex': '#FFFFFF', 'carpeta': null},
        {'palabra': 'No', 'hex': '#FFFFFF', 'carpeta': null},
        {
          'palabra': 'Animales', 
          'hex': '#FFD1A9', 
          'carpeta': ['Perro', 'Gato', 'Pájaro', 'Pez']
        },
        {
          'palabra': 'Alimentos', 
          'hex': '#FFD1A9', 
          'carpeta': ['Agua', 'Pan', 'Manzana', 'Leche']
        },
        {
          'palabra': 'Transporte', 
          'hex': '#FFD1A9', 
          'carpeta': ['Carro', 'Avión', 'Tren', 'Barco']
        },
      ];

      int generados = 0;
      final total = estructura.length;

      for (var item in estructura) {
        final palabra = item['palabra'] as String;
        final hex = item['hex'] as String;
        final carpetaItems = item['carpeta'] as List<String>?;

        setState(() => _progresoGeneracion = 'Generando "$palabra"... ($generados/$total)');

        final idArasaac = await _arasaacService.buscarIdPalabra(palabra);
        if (idArasaac != null) {
          final rutaImagen = await _arasaacService.descargarMultimedia(idArasaac, palabra, false);
          final rutaAudio = await _arasaacService.descargarMultimedia(idArasaac, palabra, true);
          
          if (rutaImagen != null) {
            Tablero? tableroCarpeta;
            
            if (carpetaItems != null) {
              tableroCarpeta = await widget.isarRepository.crearTableroSecundario(palabra);
              int posHijo = 0;
              for (var hijo in carpetaItems) {
                setState(() => _progresoGeneracion = 'Generando "$hijo" dentro de "$palabra"...');
                final idHijo = await _arasaacService.buscarIdPalabra(hijo);
                if (idHijo != null) {
                  final rImgHijo = await _arasaacService.descargarMultimedia(idHijo, hijo, false);
                  final rAudHijo = await _arasaacService.descargarMultimedia(idHijo, hijo, true);
                  if (rImgHijo != null) {
                    await widget.isarRepository.guardarNuevoPictograma(
                      tableroPadre: tableroCarpeta,
                      texto: hijo,
                      rutaImagenLocal: rImgHijo,
                      rutaAudioLocal: rAudHijo ?? '',
                      posicionIndice: posHijo,
                      colorFondoHex: '#FFD1A9',
                    );
                    posHijo++;
                  }
                }
              }
            }

            await widget.isarRepository.guardarNuevoPictograma(
              tableroPadre: tablero,
              texto: palabra,
              rutaImagenLocal: rutaImagen,
              rutaAudioLocal: rutaAudio ?? '',
              posicionIndice: posicionIndice,
              colorFondoHex: hex,
              abreTableroDestino: tableroCarpeta,
            );
            
            posicionIndice++;
            generados++;
          }
        }
      }
      
      _mostrarMensaje('¡Tablero recomendado generado correctamente!', esExito: true);
      
      if (mounted) {
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => ComunicadorScreen(
                isarRepository: widget.isarRepository,
                securityService: SecurityService(),
                perfilNino: widget.perfilNino,
              ),
            ),
          );
        }
      }

    } catch(e) {
      _mostrarMensaje('Error generando tablero recomendado: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _progresoGeneracion = '';
        });
      }
    }
  }

  Future<void> _confirmarYGuardar() async {
    if (_previewId == null) return;
    if (_tableroSeleccionadoId == null) return;
    
    setState(() => _isLoading = true);

    try {
      final tableroDestino = _tablerosDisponibles.firstWhere((t) => t.id == _tableroSeleccionadoId);

      final actuales = await widget.isarRepository.obtenerPictogramasPorTablero(tableroDestino.id);
      final posicionIndice = actuales.length;

      final rutaImagen = await _arasaacService.descargarMultimedia(_previewId!, _previewPalabra, false);
      final rutaAudio = await _arasaacService.descargarMultimedia(_previewId!, _previewPalabra, true);

      if (rutaImagen == null) {
        _mostrarMensaje('Hubo un error al descargar la imagen.');
        return;
      }

      Tablero? nuevoTableroCarpeta;
      if (_crearComoCarpeta) {
         nuevoTableroCarpeta = await widget.isarRepository.crearTableroSecundario(_previewPalabra);
      }

      await widget.isarRepository.guardarNuevoPictograma(
        tableroPadre: tableroDestino,
        texto: _previewPalabra,
        rutaImagenLocal: rutaImagen,
        rutaAudioLocal: rutaAudio ?? '', 
        posicionIndice: posicionIndice,
        colorFondoHex: _selectedColorHex,
        abreTableroDestino: nuevoTableroCarpeta,
      );

      _mostrarMensaje('¡"$_previewPalabra" añadido correctamente!', esExito: true);
      
      await _cargarPictogramas(); // Recargar carpetas por si acaso
      
      setState(() {
        _previewId = null;
        _previewPalabra = '';
        _palabraController.clear();
        _selectedColorHex = '#FFFFFF';
        _crearComoCarpeta = false;
      });

    } catch (e) {
      _mostrarMensaje('Ocurrió un error al guardar: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _eliminarPictograma(int idPictograma, String texto) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Eliminación'),
        content: Text('¿Estás seguro de que deseas eliminar el pictograma "$texto"?\n\nDesaparecerá del tablero principal.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('ELIMINAR'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    setState(() => _isLoading = true);
    try {
      await widget.isarRepository.eliminarPictograma(idPictograma);
      await _cargarPictogramas();
      _mostrarMensaje('¡Pictograma "$texto" eliminado!', esExito: true);
    } catch (e) {
      _mostrarMensaje('Error al eliminar: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Color _hexToColor(String hexString) {
    final buffer = StringBuffer();
    if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
    buffer.write(hexString.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }

  void _mostrarMensaje(String mensaje, {bool esExito = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: esExito ? Colors.green[600] : Colors.red[600],
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildPreviewBox() {
    return Center(
      child: Container(
        width: 180,
        height: 180,
        decoration: BoxDecoration(
          color: _hexToColor(_selectedColorHex),
          border: Border.all(color: Colors.grey[300]!, width: 3),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 5))
          ]
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Expanded(
              child: Image.network(
                'https://static.arasaac.org/pictograms/$_previewId/${_previewId}_300.png',
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              color: Colors.white.withValues(alpha: 0.8),
              child: Text(
                _previewPalabra.toUpperCase(),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColorSelector() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 2.8,
      ),
      itemCount: _coloresGramaticales.length,
      itemBuilder: (context, index) {
        final color = _coloresGramaticales[index];
        final isSelected = _selectedColorHex == color['hex'];
        return GestureDetector(
          onTap: () => setState(() => _selectedColorHex = color['hex']!),
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            decoration: BoxDecoration(
              color: _hexToColor(color['hex']!),
              border: Border.all(
                color: isSelected ? Colors.blue : Colors.black12,
                width: isSelected ? 3 : 1,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: isSelected ? [const BoxShadow(color: Colors.blueAccent, blurRadius: 4)] : [],
            ),
            child: Text(
              color['nombre']!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: Colors.black87,
                fontSize: 13,
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de Administración'),
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => ComunicadorScreen(
                    isarRepository: widget.isarRepository,
                    securityService: SecurityService(),
                    perfilNino: widget.perfilNino,
                  ),
                ),
              );
            }
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.people),
            tooltip: 'Cambiar Perfil',
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => SeleccionPerfilScreen(
                    isarRepository: widget.isarRepository,
                    securityService: SecurityService(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isLandscape = constraints.maxWidth > constraints.maxHeight;
            
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // --- CABECERA DE TUTOR ---
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.blueGrey[800]!, Colors.blueGrey[600]!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: Colors.blueGrey.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 5))
                      ]
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.white24,
                          child: Icon(Icons.admin_panel_settings, color: Colors.white, size: 30),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _configApp?.nombreTutor != null ? 'Hola, ${_configApp!.nombreTutor}' : 'Panel de Tutor',
                                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Gestionando el tablero de ${widget.perfilNino.nombre}',
                                style: const TextStyle(fontSize: 14, color: Colors.white70),
                              ),
                            ],
                          ),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  if (widget.esPrimerInicio) ...[
                    const Text('Vamos a armar su primer tablero.', style: TextStyle(fontSize: 16)),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: Colors.yellow[100], borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('💡 Palabras esenciales sugeridas:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                          const SizedBox(height: 8),
                          const Text('Hemos preseleccionado este vocabulario. Desmarca las que no quieras y pulsaremos la magia.', style: TextStyle(color: Colors.black54)),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8, runSpacing: 8,
                            children: _sugerencias.map((sug) {
                              return FilterChip(
                                label: Text(sug['palabra'], style: const TextStyle(fontWeight: FontWeight.bold)),
                                selected: sug['check'],
                                selectedColor: Colors.blue[200],
                                onSelected: _isLoading ? null : (bool value) {
                                  setState(() {
                                    sug['check'] = value;
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 24),
                          if (_isLoading && _progresoGeneracion.isNotEmpty) ...[
                             Text(_progresoGeneracion, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                             const SizedBox(height: 8),
                             const LinearProgressIndicator(),
                          ] else ...[
                             Column(
                               crossAxisAlignment: CrossAxisAlignment.stretch,
                               children: [
                                 ElevatedButton.icon(
                                   onPressed: _autogenerarTablero,
                                   icon: const Icon(Icons.auto_awesome),
                                   label: const Text('CREAR TABLERO BÁSICO', style: TextStyle(fontWeight: FontWeight.bold)),
                                   style: ElevatedButton.styleFrom(
                                     backgroundColor: Colors.blueAccent,
                                     foregroundColor: Colors.white,
                                     padding: const EdgeInsets.symmetric(vertical: 16),
                                   ),
                                 ),
                                 const SizedBox(height: 12),
                                 ElevatedButton.icon(
                                   onPressed: _autogenerarTableroRecomendado,
                                   icon: const Icon(Icons.account_tree),
                                   label: const Text('GENERAR TABLERO RECOMENDADO (CON CARPETAS)', style: TextStyle(fontWeight: FontWeight.bold)),
                                   style: ElevatedButton.styleFrom(
                                     backgroundColor: Colors.orange[600],
                                     foregroundColor: Colors.white,
                                     padding: const EdgeInsets.symmetric(vertical: 16),
                                   ),
                                 ),
                               ],
                             )
                          ]
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],

                  const Text('Añadir Pictograma Manualmente', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('Busca una palabra, verifica la imagen y asígnale una categoría gramatical (Color).', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 24),
                  
                  // BÚSQUEDA
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _palabraController,
                          decoration: InputDecoration(
                            labelText: 'Palabra a buscar (Ej. Jabón)',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            prefixIcon: const Icon(Icons.search),
                          ),
                          enabled: !_isLoading && _previewId == null,
                          onSubmitted: (_) => _buscarPalabra(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 1,
                        child: SizedBox(
                          height: 56, // Altura estándar del TextField
                          child: _previewId == null
                            ? ElevatedButton(
                                onPressed: _isLoading ? null : _buscarPalabra,
                                style: ElevatedButton.styleFrom(
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  backgroundColor: Colors.blueGrey,
                                  foregroundColor: Colors.white,
                                ),
                                child: _isLoading 
                                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                    : const FittedBox(child: Text('BUSCAR', style: TextStyle(fontWeight: FontWeight.bold))),
                              )
                            : ElevatedButton(
                                onPressed: () {
                                  setState(() {
                                    _previewId = null;
                                    _palabraController.clear();
                                  });
                                },
                                style: ElevatedButton.styleFrom(
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  backgroundColor: Colors.grey[300],
                                  foregroundColor: Colors.black87,
                                ),
                                child: const FittedBox(child: Text('CANCELAR', style: TextStyle(fontWeight: FontWeight.bold))),
                              ),
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // PREVISUALIZACIÓN Y COLORES (Responsivo)
                  if (_previewId != null) ...[
                    const Divider(),
                    const SizedBox(height: 16),
                    
                    if (isLandscape)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 1,
                            child: Column(
                              children: [
                                const Text('1. Previsualización', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 16),
                                _buildPreviewBox(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('2. Categoría Gramatical', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 16),
                                _buildColorSelector(),
                              ],
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        children: [
                          const Text('1. Previsualización', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          _buildPreviewBox(),
                          const SizedBox(height: 32),
                          const Text('2. Categoría Gramatical', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          _buildColorSelector(),
                        ],
                      ),
                      
                    const SizedBox(height: 32),
                    
                    const Text('3. Destino y Opciones', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!)
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('¿Dónde quieres guardar este pictograma?', style: TextStyle(color: Colors.black54, fontSize: 13)),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<int>(
                            initialValue: _tableroSeleccionadoId,
                            decoration: InputDecoration(
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
                            ),
                            items: _tablerosDisponibles.map((t) {
                              final esRaiz = t.id == widget.perfilNino.tableroPrincipalId;
                              return DropdownMenuItem<int>(
                                value: t.id,
                                child: Text(esRaiz ? '🏠 Tablero Principal' : '📁 Carpeta: ${t.nombre}'),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _tableroSeleccionadoId = val;
                                  if (val != widget.perfilNino.tableroPrincipalId) {
                                    _crearComoCarpeta = false;
                                  }
                                });
                              }
                            },
                          ),
                          if (_tableroSeleccionadoId == widget.perfilNino.tableroPrincipalId) ...[
                            const SizedBox(height: 16),
                            CheckboxListTile(
                              title: const Text('Crear como Carpeta (Agrupar)', style: TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: const Text('Crea una nueva carpeta vacía a la que podrás añadir pictogramas después.'),
                              value: _crearComoCarpeta,
                              onChanged: (val) {
                                if (val != null) setState(() => _crearComoCarpeta = val);
                              },
                              activeColor: Colors.blueAccent,
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                            )
                          ]
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _confirmarYGuardar,
                      icon: _isLoading ? const SizedBox.shrink() : const Icon(Icons.download),
                      label: _isLoading
                          ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                          : const FittedBox(child: Text('CONFIRMAR Y DESCARGAR', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        backgroundColor: Colors.green[600],
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                  
                  const SizedBox(height: 48),
                  const Divider(thickness: 2),
                  const SizedBox(height: 24),
                  
                  // GESTIONAR TABLERO
                  const Text('Gestionar Tablero Actual', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('Aquí puedes ver todo el vocabulario que tiene el niño/a actualmente. Usa el botón rojo para eliminarlos si ya no son necesarios.', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 24),
                  
                  if (_pictogramasGuardados.isEmpty)
                    const Center(child: Text('No hay pictogramas en el tablero principal', style: TextStyle(fontStyle: FontStyle.italic)))
                  else
                    Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: _pictogramasGuardados.map((pic) {
                        return Container(
                          width: 140,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _hexToColor(pic.colorFondoHex ?? '#FFFFFF'),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.black12, width: 2),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))
                            ],
                          ),
                          child: Column(
                            children: [
                              if (pic.rutaImagenLocal.isNotEmpty)
                                Image.file(
                                  File(pic.rutaImagenLocal),
                                  height: 80,
                                  width: 80,
                                  fit: BoxFit.contain,
                                )
                              else
                                const Icon(Icons.image_not_supported, size: 80, color: Colors.grey),
                              const SizedBox(height: 8),
                              Text(pic.texto.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 4),
                              IconButton(
                                icon: const Icon(Icons.delete_forever, color: Colors.redAccent, size: 32),
                                onPressed: _isLoading ? null : () => _eliminarPictograma(pic.id, pic.texto),
                                tooltip: 'Eliminar ${pic.texto}',
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 48),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
