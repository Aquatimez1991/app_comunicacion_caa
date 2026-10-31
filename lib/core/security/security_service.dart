import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecurityService {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static const String _pinKey = 'ADMIN_PIN';

  /// Guarda el PIN de forma segura usando el Keystore/Keychain
  Future<void> savePin(String pin) async {
    await _storage.write(key: _pinKey, value: pin);
  }

  /// Recupera el PIN guardado. Retorna nulo si no se ha configurado aún.
  Future<String?> getPin() async {
    return await _storage.read(key: _pinKey);
  }

  /// Compara el PIN ingresado con el PIN almacenado de forma segura
  Future<bool> verifyPin(String inputPin) async {
    final savedPin = await getPin();
    return savedPin == inputPin;
  }

  /// Verifica si la aplicación ya tiene un PIN configurado
  Future<bool> isPinConfigured() async {
    final savedPin = await getPin();
    return savedPin != null && savedPin.isNotEmpty;
  }
}
