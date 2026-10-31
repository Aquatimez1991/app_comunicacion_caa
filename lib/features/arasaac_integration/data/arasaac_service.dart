import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/utils/logger.dart';

class ArasaacService {
  final Dio _dio = Dio();

  String _normalizeForSearch(String input) {
    var output = input.toLowerCase().trim();
    // NO reemplazamos la 'ñ' porque Arasaac sí la soporta (y distingue n de ñ)
    output = output.replaceAll('á', 'a').replaceAll('é', 'e').replaceAll('í', 'i').replaceAll('ó', 'o').replaceAll('ú', 'u');
    return output;
  }

  /// 1. Busca el ID de una palabra en la API de ARASAAC
  Future<int?> buscarIdPalabra(String palabra) async {
    try {
      // Limpiamos y codificamos la palabra para que sea segura en la URL
      final palabraLimpia = _normalizeForSearch(palabra);
      final encodedPalabra = Uri.encodeComponent(palabraLimpia);
      
      final response = await _dio.get(
        'https://api.arasaac.org/api/pictograms/es/search/$encodedPalabra',
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        if (data.isNotEmpty) {
          // Retornamos el _id del primer pictograma encontrado
          return data[0]['_id'] as int;
        }
      }
      return null;
    } catch (e) {
      AppLogger.error('Error buscando ID para la palabra "$palabra"', e);
      return null;
    }
  }

  /// 2. Descarga el archivo multimedia y retorna la ruta física local absoluta
  Future<String?> descargarMultimedia(int id, String palabra, bool esAudio) async {
    try {
      final palabraLimpia = _normalizeForSearch(palabra);
      final encodedPalabra = Uri.encodeComponent(palabraLimpia);
      
      // Determinamos la URL dependiendo si solicitamos Audio o Imagen (PNG)
      final url = esAudio 
          ? 'https://static.arasaac.org/locutions/es/$encodedPalabra.mp3'
          : 'https://static.arasaac.org/pictograms/$id/${id}_300.png';

      // Obtenemos el directorio seguro y privado de la aplicación
      final dir = await getApplicationDocumentsDirectory();
      
      // Creamos una subcarpeta 'arasaac_media' para mantener el orden
      final folderPath = '${dir.path}/arasaac_media';
      final directory = Directory(folderPath);
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      // Definimos el nombre del archivo y la ruta final
      final fileName = esAudio ? '${id}_$palabra.mp3' : '${id}_$palabra.png';
      final filePath = '$folderPath/$fileName';

      // Usamos dio.download para streamear y guardar el binario directo a disco
      await _dio.download(url, filePath);

      // Si todo sale bien, retornamos la ruta absoluta
      return filePath;
    } on DioException catch (e) {
      if (esAudio && e.response?.statusCode == 404) {
        // Si el audio no existe, permitimos continuar retornando ruta vacía
        AppLogger.log('Audio no encontrado para "$palabra", se usará sin audio.');
        return '';
      }
      AppLogger.error('Error descargando multimedia', e);
      return null;
    } catch (e) {
      AppLogger.error('Error descargando multimedia', e);
      return null;
    }
  }
}
