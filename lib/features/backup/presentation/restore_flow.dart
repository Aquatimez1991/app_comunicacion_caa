import 'package:flutter/material.dart';
import '../application/backup_service.dart';
import '../data/backup_files.dart';

/// Elige, comprueba y confirma una copia. Devuelve `null` si el adulto cancela.
Future<RestoreResult?> pickAndRestoreBackup(
  BuildContext context, {
  required BackupService service,
  required BackupFiles files,
}) async {
  final bytes = await files.open();
  if (bytes == null) return null;
  final contents = service.read(bytes);
  if (!context.mounted) return null;
  final date = MaterialLocalizations.of(
    context,
  ).formatCompactDate(contents.createdAt);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: const Text('Restaurar copia'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Copia del $date'),
          const SizedBox(height: 12),
          for (final profile in contents.profiles)
            Text('• ${profile.name}: ${profile.pictures} casillas'),
          const SizedBox(height: 12),
          const Text(
            'Se añadirán como perfiles nuevos. Los perfiles que ya están en este dispositivo no cambian.',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Restaurar'),
        ),
      ],
    ),
  );
  if (confirmed != true) return null;
  return service.restore(contents);
}

String describeRestore(RestoreResult result) {
  final names = result.profiles.map((p) => p.nombre).join(', ');
  final voice = result.voiceReset.isEmpty
      ? ''
      : ' La voz elegida no está en este dispositivo: se usará la voz en español '
            'predeterminada. Revísala en Preferencias (${result.voiceReset.join(', ')}).';
  return 'Perfiles añadidos: $names.$voice';
}
