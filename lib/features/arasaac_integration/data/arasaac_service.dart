import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

class ArasaacResult {
  final int id;
  final List<String> keywords;
  const ArasaacResult(this.id, this.keywords);
  String get imageUrl =>
      'https://static.arasaac.org/pictograms/$id/${id}_300.png';
  String get label => keywords.isEmpty ? 'Símbolo $id' : keywords.first;
}

class ArasaacService {
  final Dio _dio;
  ArasaacService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 30),
            ),
          );

  String _normalize(String input) => input
      .toLowerCase()
      .trim()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');

  Future<List<ArasaacResult>> search(String query) async {
    if (query.trim().isEmpty) return [];
    try {
      final response = await _dio.get(
        'https://api.arasaac.org/api/pictograms/es/search/${Uri.encodeComponent(_normalize(query))}',
      );
      if (response.data is! List) {
        throw const FormatException('Respuesta inválida');
      }
      return (response.data as List)
          .whereType<Map>()
          .where((item) => item['_id'] is int)
          .map(
            (item) => ArasaacResult(
              item['_id'] as int,
              (item['keywords'] is List ? item['keywords'] as List : [])
                  .whereType<Map>()
                  .map((k) => k['keyword'])
                  .whereType<String>()
                  .toList(),
            ),
          )
          .toList();
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return [];
      rethrow;
    }
  }

  // Compatibilidad con clientes anteriores. La interfaz nueva muestra todos los resultados.
  Future<int?> buscarIdPalabra(String palabra) async {
    final results = await search(palabra);
    return results.isEmpty ? null : results.first.id;
  }

  Future<String?> descargarMultimedia(
    int id,
    String palabra,
    bool esAudio,
  ) async {
    final base = await getApplicationDocumentsDirectory();
    final folder = Directory('${base.path}/arasaac_media');
    await folder.create(recursive: true);
    final suffix = esAudio ? 'mp3' : 'png';
    final file = File('${folder.path}/arasaac_$id.$suffix');
    final temporary = File('${file.path}.tmp');
    final url = esAudio
        ? 'https://static.arasaac.org/locutions/es/${Uri.encodeComponent(_normalize(palabra))}.mp3'
        : 'https://static.arasaac.org/pictograms/$id/${id}_300.png';
    try {
      await _dio.download(url, temporary.path);
      final bytes = await temporary.readAsBytes();
      if (bytes.isEmpty ||
          (!esAudio &&
              (bytes.length < 8 ||
                  bytes[0] != 137 ||
                  bytes[1] != 80 ||
                  bytes[2] != 78 ||
                  bytes[3] != 71))) {
        throw const FormatException(
          'El recurso recibido no es una imagen PNG válida',
        );
      }
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
      return file.path;
    } on DioException catch (error) {
      if (esAudio && error.response?.statusCode == 404) return '';
      rethrow;
    } finally {
      if (await temporary.exists()) await temporary.delete();
    }
  }
}
