import 'dart:convert';
import 'dart:io';
import 'package:app_comunicacion_caa/features/board_templates/data/default_board_catalog.dart';

// Preparación del paquete; no se ejecuta desde la aplicación.
Future<void> main() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  final folder = Directory('assets/pictograms');
  await folder.create(recursive: true);
  final manifestFile = File('${folder.path}/catalog.json');
  final manifest = await manifestFile.exists()
      ? jsonDecode(await manifestFile.readAsString()) as Map<String, dynamic>
      : <String, dynamic>{};
  final selections =
      jsonDecode(await File('${folder.path}/selection.json').readAsString())
          as Map<String, dynamic>;
  final queries = DefaultBoardCatalog.all
      .expand((t) => t.searches)
      .toSet()
      .toList();
  final failed = <String>[];
  int cursor = 0;
  Future<dynamic> get(Uri uri, {bool bytes = false}) async {
    final request = await client.getUrl(uri);
    final response = await request.close().timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw HttpException('${response.statusCode}', uri: uri);
    }
    final data = await response.fold<List<int>>([], (a, b) => a..addAll(b));
    return bytes ? data : jsonDecode(utf8.decode(data));
  }

  Future<void> worker() async {
    while (cursor < queries.length) {
      final query = queries[cursor++];
      if (manifest.containsKey(query) &&
          (selections[query] == null ||
              manifest[query]['id'] == selections[query]['id']) &&
          await File(manifest[query]['asset'] as String).exists()) {
        continue;
      }
      try {
        final selection = selections[query] as Map<String, dynamic>?;
        final data = selection != null
            ? [
                {
                  '_id': selection['id'],
                  'keywords': (selection['keywords'] as List)
                      .map((k) => {'keyword': k})
                      .toList(),
                },
              ]
            : await get(
                    Uri.https(
                      'api.arasaac.org',
                      '/api/pictograms/es/search/$query',
                    ),
                  )
                  as List;
        if (data.isEmpty) throw StateError('Sin resultados');
        final exact = data.where(
          (d) => (d['keywords'] as List).any(
            (k) => k['keyword'].toString().toLowerCase() == query.toLowerCase(),
          ),
        );
        final selected = exact.isNotEmpty ? exact.first : data.first;
        final id = selected['_id'] as int;
        final asset = '${folder.path}/$id.png';
        if (!await File(asset).exists()) {
          final bytes =
              await get(
                    Uri.https(
                      'static.arasaac.org',
                      '/pictograms/$id/${id}_300.png',
                    ),
                    bytes: true,
                  )
                  as List<int>;
          if (bytes.length < 8 || bytes[0] != 137 || bytes[1] != 80) {
            throw StateError('PNG inválido');
          }
          await File(asset).writeAsBytes(bytes, flush: true);
        }
        manifest[query] = {
          'id': id,
          'asset': asset,
          'keywords': (selected['keywords'] as List)
              .map((k) => k['keyword'])
              .toList(),
          'source': 'https://arasaac.org/pictograms/es/$id',
          'license': 'CC BY-NC-SA',
          'attribution': 'Sergio Palao · ARASAAC · Gobierno de Aragón',
          if (selection != null) 'selectionReason': selection['reason'],
        };
        stdout.writeln('$query -> $id');
      } catch (e) {
        failed.add(query);
        stderr.writeln('$query: $e');
      }
    }
  }

  await Future.wait(List.generate(4, (_) => worker()));
  await manifestFile.writeAsString(
    const JsonEncoder.withIndent('  ').convert(manifest),
    flush: true,
  );
  client.close();
  stdout.writeln(
    'Recursos: ${manifest.length}/${queries.length}. Pendientes: ${failed.join(', ')}',
  );
  if (failed.isNotEmpty) exitCode = 1;
  for (final template in DefaultBoardCatalog.all) {
    stdout.writeln(
      '${template.title}: ${template.core.length} núcleo, ${template.categories.length} categorías, ${template.total} casillas',
    );
  }
}
