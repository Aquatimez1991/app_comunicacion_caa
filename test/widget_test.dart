// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:app_comunicacion_caa/core/database/isar_repository.dart';
import 'package:app_comunicacion_caa/core/security/security_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_comunicacion_caa/main.dart';

void main() {
  testWidgets('App starts and shows PinSetupScreen when hasPin is false', (WidgetTester tester) async {
    // 1. Instanciamos los servicios (Nota: en un test real Isar requiere configuración de path temporal)
    final isarRepository = IsarRepository();
    final securityService = SecurityService();

    // 2. Corregimos la línea 18: cambiamos null por un booleano real (false para configuración inicial)
    await tester.pumpWidget(MyApp(
      isarRepository: isarRepository,
      securityService: securityService,
      hasPin: false,
    ));

    // 3. Verificamos que se muestra la pantalla de configuración inicial
    // (Ya no buscamos un contador '0', sino elementos de tu app real)
    expect(find.text('Configuración Inicial'), findsOneWidget);
    expect(find.text('Establecer PIN de Administrador'), findsOneWidget);
    
    // Verificamos que existen los campos de texto para el PIN
    expect(find.byType(TextField), findsNWidgets(2));
  });
}
