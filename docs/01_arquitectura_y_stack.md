# Arquitectura y Stack Tecnológico

## Descripción del Proyecto
Aplicación móvil de Comunicación Aumentativa y Alternativa (CAA) diseñada para niños con autismo no verbales.
Los tableros y pictogramas se almacenan localmente. Las plantillas incluidas se instalan sin red; la búsqueda de nuevos símbolos requiere conexión. La voz depende del motor y los recursos instalados. La latencia no se ha caracterizado en dispositivos finales.

## Stack
- Framework: Flutter (Dart)
- Persistencia Local: Isar Database
- Networking (Archivos pesados): Dio
- Manejo de Archivos: path_provider
- Audio: just_audio o audioplayers
- Seguridad: PIN local y canal nativo Android Lock Task (estado real, fijación personal y dispositivo dedicado)

## Estructura de Carpetas (Feature-First)
- `core/`: Transversal (database, network, utils, constants).
- `features/communicator/`: Interfaz para el niño.
- `features/admin/`: Panel de padres.
- `features/arasaac_integration/`: Consulta y descarga de pictogramas.
- `shared/`: Modelos de base de datos, widgets compartidos.

## Rediseño del comunicador

- `features/communicator/application/`: estado de sesión, navegación, frase y conservación del orden. `ChangeNotifier` del SDK, sin otro gestor de estado.
- `features/board_templates/`: catálogo tipado, vista previa e instalación de plantillas en una transacción Isar, tras preparar los archivos.
- `core/preferences/`: preferencias por perfil y orden explícito de casillas en JSON privado, con copia anterior recuperable. No se cambió el esquema Isar.
- `core/resources/`: copia del paquete de pictogramas incluido hacia el almacenamiento privado.
- `core/theme/`: tema Material compartido. `flutter_localizations`, del SDK, presenta los controles de plataforma en español.
- `core/audio/`: comandos de voz serializados, cancelación de solicitudes obsoletas y estado observable de error/reproducción.

La aplicación conserva Flutter 3.38.1 / Dart 3.10.0 del entorno revisado. Las dependencias resueltas se registran en pubspec.lock. El build Android local requiere JDK 17 en este entorno.
