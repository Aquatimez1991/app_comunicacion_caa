import 'package:isar/isar.dart';
import 'pictograma.dart';

part 'tablero.g.dart';

@collection
class Tablero {
  Id id = Isar.autoIncrement;

  late String nombre;

  /// Indica si es la pantalla de inicio por defecto
  bool esPrincipal = false;

  /// Cantidad de columnas para adaptar el GridView (Por defecto 3)
  int cantidadColumnas = 3;

  /// Relación Inversa (Backlink): Obtiene todos los pictogramas
  /// que apuntan a este tablero como su 'tableroPadre'
  @Backlink(to: 'tableroPadre')
  final pictogramas = IsarLinks<Pictograma>();
}
