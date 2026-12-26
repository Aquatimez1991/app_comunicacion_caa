import 'pictograma.dart';

/// Extensión de las grabaciones hechas con la aplicación.
const familyVoiceExtension = '.m4a';

/// Suficiente para una palabra o una frase breve.
const maxFamilyVoice = Duration(seconds: 10);

extension FamilyVoice on Pictograma {
  /// Grabación familiar, o nulo para usar la voz del dispositivo.
  ///
  /// Los tableros antiguos pueden conservar locuciones `.mp3` de ARASAAC que
  /// nunca llegaron a sonar. Reproducirlas cambiaría la voz que el niño conoce.
  String? get familyVoice =>
      rutaAudioLocal.endsWith(familyVoiceExtension) ? rutaAudioLocal : null;
}
