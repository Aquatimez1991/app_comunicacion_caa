# Flujos de Usuario y UI

## 1. Onboarding y Selección de Perfil
- **Splash & Setup Inicial**: Si es el primer uso, la app solicita el nombre del Tutor y configura el PIN Maestro.
- **Selección de Perfiles**: Pantalla principal donde se muestran todos los niños registrados. Desde aquí se puede:
  1. Entrar al comunicador de un niño específico.
  2. Registrar un nuevo niño (solicita su nombre, preferencias y color de avatar).
  3. Ingresar al Panel de Administración (mediante PIN).

## 2. Modo Comunicador (El Niño)
- Interfaz inmersiva sin botón de regreso en el tablero principal.
- Vista basada en `GridView.builder`.
- Los botones cargan imágenes locales con `Image.file()`.
- Al tocar un botón, se reproduce el audio inmediatamente.
- **Navegación por Carpetas:** Si el pictograma tiene un tablero destino (ej. "Animales"), la app navega a ese sub-tablero. En los sub-tableros sí aparece un botón 🏠 para regresar al inicio.
- Mecanismo de salida oculto: Para salir del comunicador y volver a la selección de perfiles o administración, se requiere un toque en un botón protegido o botón físico de atrás interceptado que solicite un PIN.

## 3. Modo Administrador (El Tutor)
- Protegido por PIN.
- Permite cambiar rápidamente entre los perfiles de los diferentes niños desde el AppBar.
- Permite la **Generación Automática de Tableros**:
  - Tablero Básico.
  - Tablero Recomendado (con sub-carpetas como Animales, Alimentos y Transporte ya organizadas).
- Permite la gestión manual de pictogramas integrando la API de ARASAAC:
  - Búsqueda en tiempo real.
  - Selección de categoría gramatical (color de fondo).
  - **Selector de Destino:** Elegir si el pictograma se guarda en la raíz o dentro de una carpeta existente.
  - **Agrupación:** Opción para crear un pictograma que actúe como una nueva carpeta vacía.
