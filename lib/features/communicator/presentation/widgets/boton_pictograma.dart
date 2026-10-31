import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/preferences/profile_settings.dart';
import '../../../../shared/models/pictograma.dart';
import '../../../../shared/models/tablero.dart';

class BotonPictograma extends StatelessWidget {
  final Pictograma pictograma;
  final ValueChanged<Tablero>? onTableroDestino;
  final ValueChanged<Pictograma>? onPictogramaTap;
  final ProfileSettings settings;
  final bool enabled;
  const BotonPictograma({
    super.key,
    required this.pictograma,
    this.onTableroDestino,
    this.onPictogramaTap,
    this.settings = const ProfileSettings(),
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final folder = pictograma.abreTableroDestino.value;
    void activate() {
      if (folder != null && onTableroDestino != null) {
        onTableroDestino!(folder);
      } else {
        onPictogramaTap?.call(pictograma);
      }
    }

    final hex = pictograma.colorFondoHex?.replaceAll('#', '');
    final parsed = hex != null && RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)
        ? int.tryParse('FF$hex', radix: 16)
        : null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: folder == null
          ? pictograma.texto
          : 'Abrir tablero: ${pictograma.texto}',
      hint: folder != null
          ? 'Conserva tu mensaje'
          : settings.mode == CommunicationMode.direct
          ? 'Decir mensaje'
          : 'Añadir al mensaje',
      onTap: enabled ? activate : null,
      child: ExcludeSemantics(
        child: Material(
          color: parsed == null ? Colors.white : Color(parsed),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFABB9AE)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? activate : null,
            splashFactory:
                settings.motion && !MediaQuery.disableAnimationsOf(context)
                ? InkRipple.splashFactory
                : NoSplash.splashFactory,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: pictograma.rutaImagenLocal.isEmpty
                        ? const Icon(
                            Icons.image_not_supported_outlined,
                            size: 36,
                            color: Color(0xFF53665D),
                          )
                        : Image.file(
                            File(pictograma.rutaImagenLocal),
                            fit: BoxFit.contain,
                            cacheWidth: 300,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.image_not_supported_outlined,
                              size: 36,
                              color: Color(0xFF53665D),
                            ),
                          ),
                  ),
                  const SizedBox(height: 8),
                  if (folder != null)
                    const Icon(
                      Icons.folder_open_outlined,
                      size: 20,
                      color: Color(0xFF20332F),
                    ),
                  Text(
                    settings.uppercase
                        ? pictograma.texto.toUpperCase()
                        : pictograma.texto,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: settings.labelSize,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF20332F),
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
}
