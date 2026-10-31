import 'package:isar/isar.dart';

part 'perfil_nino.g.dart';

@collection
class PerfilNino {
  Id id = Isar.autoIncrement;
  
  String nombre = '';
  String? comidaFavorita;
  String? actividadFavorita;
  bool vozFemenina = true;
  
  String avatarHexColor = '#B0F2B6'; 

  int tableroPrincipalId = -1;
}
