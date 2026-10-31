# Seguridad y Kiosk Mode

## Kiosk Mode (Screen Pinning)
- La aplicación usará un plugin de Kiosk Mode para impedir que el usuario pueda salir de la app, ir al Home de Android o abrir notificaciones.
- Esto es vital para evitar distracciones en el niño.

## Desbloqueo (PIN de Seguridad)
- Para salir del Modo Comunicador o entrar a editar (Modo Admin), se requiere un PIN numérico.
- La pantalla para introducir el PIN solo se invoca mediante un gesto "oculto" (ej: presionar 3 segundos una esquina de la pantalla).
- Si el PIN es correcto, se desactiva el Kiosk Mode (si es necesario) y se abre el panel de administración.
