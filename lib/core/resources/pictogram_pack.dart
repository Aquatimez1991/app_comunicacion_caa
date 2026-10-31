import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class PictogramPack {
  final AssetBundle bundle;
  final Directory? directory;
  Map<String, dynamic>? _catalog;
  PictogramPack({AssetBundle? bundle, this.directory})
    : bundle = bundle ?? rootBundle;
  static final instance = PictogramPack();

  Future<Map<String, dynamic>> get catalog async => _catalog ??=
      jsonDecode(await bundle.loadString('assets/pictograms/catalog.json'))
          as Map<String, dynamic>;

  Future<String> install(String search) async {
    final entry = (await catalog)[search] as Map<String, dynamic>?;
    if (entry == null) throw StateError('Recurso no incluido: $search');
    final base = directory ?? await getApplicationDocumentsDirectory();
    final folder = Directory('${base.path}/arasaac_media');
    await folder.create(recursive: true);
    final file = File('${folder.path}/arasaac_${entry['id']}.png');
    final data = await bundle.load(entry['asset'] as String);
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    // Reescribir desde el paquete también repara una descarga local incompleta.
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}
