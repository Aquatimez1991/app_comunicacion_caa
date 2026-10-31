import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> queries) async {
  if (queries.isEmpty) {
    stdout.writeln('Uso: dart tool/review_pictogram_candidates.dart "palabra"');
    return;
  }
  final client = HttpClient();
  final directory = Directory('.artifacts/pictogram-candidates');
  await directory.create(recursive: true);
  final catalog = <String, dynamic>{};
  for (final query in queries) {
    final request = await client.getUrl(
      Uri.https('api.arasaac.org', '/api/pictograms/es/search/$query'),
    );
    final response = await request.close();
    if (response.statusCode != 200) {
      await response.drain<void>();
      continue;
    }
    final items =
        jsonDecode(await response.transform(utf8.decoder).join()) as List;
    for (final item in items.take(16)) {
      final id = item['_id'] as int;
      final keywords = (item['keywords'] as List)
          .map((k) => k['keyword'])
          .toList();
      final path = '${directory.path}/$id.png';
      if (!await File(path).exists()) {
        final imageRequest = await client.getUrl(
          Uri.https('static.arasaac.org', '/pictograms/$id/${id}_300.png'),
        );
        final imageResponse = await imageRequest.close();
        if (imageResponse.statusCode != 200) {
          await imageResponse.drain<void>();
          continue;
        }
        await imageResponse.pipe(File(path).openWrite());
      }
      catalog['$query / $id'] = {'id': id, 'asset': path, 'keywords': keywords};
      stdout.writeln('$query / $id: ${keywords.join(', ')}');
    }
  }
  await File(
    '${directory.path}/catalog.json',
  ).writeAsString(jsonEncode(catalog));
  client.close();
}
