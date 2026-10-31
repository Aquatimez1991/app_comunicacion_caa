import 'package:isar/isar.dart';
import 'tablero.dart';

part 'pictograma.g.dart';

@collection
class Pictograma {
  Id id = Isar.autoIncrement;

  late String texto;

  /// Ruta física absoluta del archivo .png en el dispositivo local
  late String rutaImagenLocal;

  /// Ruta física absoluta del archivo .mp3 en el dispositivo local
  late String rutaAudioLocal;

  /// El orden o posición en la cuadrícula (GridView)
  late int posicionIndice;

  /// Color de fondo del botón (Opcional). Guardado en formato Hexadecimal (Ej. '#FF0000')
  String? colorFondoHex;

  /// Relación: El tablero donde se dibuja este botón
  final tableroPadre = IsarLink<Tablero>();

  /// Relación (Opcional): Si este botón actúa como "carpeta", 
  /// apunta al Tablero que debe abrirse al presionarlo.
  final abreTableroDestino = IsarLink<Tablero>();
}
