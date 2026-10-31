import 'package:flutter/foundation.dart';

/// Clase utilitaria para manejar los logs de la aplicación.
/// Garantiza que no se imprima información en la consola en producción.
class AppLogger {
  /// Imprime un mensaje informativo solo en modo Debug.
  static void log(String message) {
    if (kDebugMode) {
      debugPrint(message);
    }
  }

  /// Imprime un error con su traza solo en modo Debug.
  static void error(String message, [dynamic error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      debugPrint('ERROR: $message');
      if (error != null) {
        debugPrint(error.toString());
      }
      if (stackTrace != null) {
        debugPrint(stackTrace.toString());
      }
    }
  }
}
