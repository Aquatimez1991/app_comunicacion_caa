import 'package:isar/isar.dart';

part 'config_app.g.dart';

@collection
class ConfigApp {
  Id id = 1; // Siempre 1 porque es un singleton local
  
  String? nombreNino;
  String? nombreTutor;
  
  String? comidaFavorita;
  String? actividadFavorita;
  
  // Preferencia de TTS: true = Femenina, false = Masculina
  bool vozFemenina = true; 
  
  // Para saber si debe mostrar Onboarding
  bool isFirstRun = true;
}
