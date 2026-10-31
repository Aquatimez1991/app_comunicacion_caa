import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../shared/models/pictograma.dart';
import '../../../../shared/models/tablero.dart';
import '../../../../core/audio/audio_service.dart';

class BotonPictograma extends StatefulWidget {
  final Pictograma pictograma;
  final Function(Tablero)? onTableroDestino;
  final Function(Pictograma)? onPictogramaTap;

  const BotonPictograma({
    super.key,
    required this.pictograma,
    this.onTableroDestino,
    this.onPictogramaTap,
  });

  @override
  State<BotonPictograma> createState() => _BotonPictogramaState();
}

class _BotonPictogramaState extends State<BotonPictograma> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  final AudioService _audioService = AudioService(); 

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.90).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    _animController.forward().then((_) => _animController.reverse());

    // Al presionar, notificamos al padre (Cinta de oraciones) si existe el callback
    if (widget.onPictogramaTap != null) {
      widget.onPictogramaTap!(widget.pictograma);
    } else {
      // Si no hay callback, reproducimos el audio directamente (comportamiento fallback)
      _audioService.playAudioFisico(
        widget.pictograma.rutaAudioLocal, 
        textoTTS: widget.pictograma.texto
      );
    }

    if (widget.pictograma.abreTableroDestino.value != null && widget.onTableroDestino != null) {
      await Future.delayed(const Duration(milliseconds: 100));
      widget.onTableroDestino!(widget.pictograma.abreTableroDestino.value!);
    }
  }

  Color _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return Colors.white;
    try {
      final buffer = StringBuffer();
      if (hex.length == 6 || hex.length == 7) buffer.write('ff');
      buffer.write(hex.replaceFirst('#', ''));
      return Color(int.parse(buffer.toString(), radix: 16));
    } catch (e) {
      return Colors.white;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = _parseColor(widget.pictograma.colorFondoHex);
    final hasImage = widget.pictograma.rutaImagenLocal.isNotEmpty;

    return ScaleTransition(
      scale: _scaleAnimation,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(24.0), 
        elevation: 6.0,
        shadowColor: Colors.black38,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _handleTap,
          splashColor: Colors.white.withValues(alpha: 0.6),
          highlightColor: Colors.black.withValues(alpha: 0.1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: hasImage
                      ? Image.file(
                          File(widget.pictograma.rutaImagenLocal),
                          fit: BoxFit.contain,
                          cacheWidth: 200, 
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.image_not_supported, size: 50, color: Colors.grey),
                        )
                      : const Icon(Icons.image, size: 50, color: Colors.grey),
                ),
              ),
              Expanded(
                flex: 1,
                child: Container(
                  color: Colors.white.withValues(alpha: 0.7),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      widget.pictograma.texto.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w900,
                        fontSize: 18.0,
                        letterSpacing: 1.0,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
