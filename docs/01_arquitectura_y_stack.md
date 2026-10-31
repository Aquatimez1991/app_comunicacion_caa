# Arquitectura y Stack Tecnológico

## Descripción del Proyecto
Aplicación móvil de Comunicación Aumentativa y Alternativa (CAA) diseñada para niños con autismo no verbales.
Se basa en una premisa "Offline-First", asegurando cero latencia y funcionamiento sin internet.

## Stack
- Framework: Flutter (Dart)
- Persistencia Local: Isar Database
- Networking (Archivos pesados): Dio
- Manejo de Archivos: path_provider
- Audio: just_audio o audioplayers
- Seguridad: kiosk_mode

## Estructura de Carpetas (Feature-First)
- `core/`: Transversal (database, network, utils, constants).
- `features/communicator/`: Interfaz para el niño.
- `features/admin/`: Panel de padres.
- `features/arasaac_integration/`: Consulta y descarga de pictogramas.
- `shared/`: Modelos de base de datos, widgets compartidos.
