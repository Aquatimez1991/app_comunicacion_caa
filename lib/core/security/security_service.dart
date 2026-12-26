import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecurityService {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static const String _pinKey = 'ADMIN_PIN';
  static const String _recoveryKey = 'ADMIN_RECOVERY_CODE';

  /// Sin 0/O, 1/I/L: el código se copia a mano.
  static const String _recoveryAlphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  static bool isValidPin(String pin) => RegExp(r'^\d{4,6}$').hasMatch(pin);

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

  /// Código vigente, o nulo en instalaciones anteriores que aún no lo crearon.
  Future<String?> getRecoveryCode() => _storage.read(key: _recoveryKey);

  /// Crea un código nuevo; el anterior deja de servir.
  Future<String> createRecoveryCode() async {
    final random = Random.secure();
    String group() => List.generate(
      4,
      (_) => _recoveryAlphabet[random.nextInt(_recoveryAlphabet.length)],
    ).join();
    final code = '${group()}-${group()}';
    await _storage.write(key: _recoveryKey, value: code);
    return code;
  }

  /// Admite minúsculas, espacios y el guion omitido.
  Future<bool> verifyRecoveryCode(String input) async {
    String normalize(String value) =>
        value.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
    final saved = await getRecoveryCode();
    return saved != null && normalize(saved) == normalize(input);
  }
}
