# Acceso adulto y bloqueo del tablero

El PIN protege la administración y el cambio de perfil desde el comunicador. El botón Atrás navega dentro del tablero; en la raíz solicita acceso adulto. Ayuda, rechazo, descanso y detener voz siguen disponibles.

## Opción por niño

Entrar en **Acceso de adulto → Preferencias → Bloquear salida a otras aplicaciones**, elegir el estado y pulsar **Guardar preferencias**. Al volver al tablero se aplica lo guardado. El valor inicial es activado, también para preferencias antiguas sin este campo, conservando la intención del modo infantil anterior. Cada perfil puede tener un valor distinto.

El bloqueo se solicita al abrir el tablero, no al arrancar la aplicación ni durante el alta o la selección de perfiles. Solo tras un PIN válido se solicita salir del bloqueo para administrar. Al volver se recargan las preferencias; al cambiar de perfil no se bloquea la selección de perfiles. Desactivar deja disponibles Inicio y el cambio de aplicación, manteniendo el PIN administrativo.

## Protección real en Android

Se consulta `ActivityManager.lockTaskModeState` y se distingue:

- `LOCK_TASK_MODE_LOCKED`: bloqueo administrado; con la política de Tuki Tuki solo se permite este paquete y se deshabilitan Inicio, Recientes y notificaciones durante el bloqueo.
- `LOCK_TASK_MODE_PINNED`: fijación de pantalla personal. Android solicita confirmación y permite salir con sus controles del sistema; no equivale a bloqueo completo.
- `LOCK_TASK_MODE_NONE`: sin bloqueo. Se muestra un aviso si el perfil lo solicita pero Android todavía no lo ha activado.
- Error o plataforma sin canal: estado no verificable; nunca se muestra un estado completo anterior como vigente.

La pantalla inmersiva no constituye por sí misma un bloqueo. La consulta periódica y al reanudar actualiza el estado sin volver a abrir la petición de fijación cancelada. Las operaciones de entrada/salida se serializan para que una entrada pendiente termine antes de liberar el dispositivo al adulto.

## Preparar un dispositivo dedicado

Para impedir que el niño salga a YouTube u otras aplicaciones, Android requiere que un controlador de políticas autorice Lock Task. Se añadió `CommunicatorDeviceAdminReceiver`, sin permisos de borrado, cámara o cambios de contraseña. Declarar el receptor o activar un administrador tradicional no convierte por sí solo la aplicación en propietario del dispositivo.

Si Tuki Tuki ya es propietario del dispositivo, al activar el tablero configura exclusivamente su paquete en `setLockTaskPackages` y `LOCK_TASK_FEATURE_NONE` en Android 9 o posterior. Si lo administra otro DPC, dicho administrador debe autorizar Tuki Tuki y configurar las restricciones correspondientes. La aplicación no se aprovisiona como propietario de forma automática ni altera la configuración del teléfono personal.

Para desarrollo, sobre un emulador nuevo sin cuentas o un equipo dedicado preparado para pruebas, después de instalar el APK:

```powershell
# Sustituir el identificador por el emulador de pruebas; no usar sin -s.
adb -s <emulador_de_pruebas> shell dpm set-device-owner com.caa.app_comunicacion_caa/.CommunicatorDeviceAdminReceiver
```

No ejecutar este aprovisionamiento en un equipo personal con datos. La preparación de un dispositivo real debe planificarse con su adulto responsable; los requisitos de Android pueden exigir un equipo recién preparado. No se restablece ni se aprovisiona ningún dispositivo del usuario como parte de las pruebas del proyecto.

Recuperación habitual: abrir Acceso de adulto, introducir el PIN, administrar y desactivar la opción si se necesita salir libremente. Antes de entregar un equipo dedicado comprobar el PIN y el retorno adulto, y anotar el código de recuperación: permite crear otro PIN desde el diálogo **Olvidé el PIN** sin salir del bloqueo. Guardar ambos bajo control adulto. El bloqueo se aplica a la sesión del tablero, no sustituye el aprovisionamiento de arranque ni convierte la aplicación en un launcher del sistema.

## Prueba en el dispositivo final

1. Activar, guardar y volver al tablero: comprobar el estado real.
2. En un dispositivo dedicado, probar Inicio, Recientes, gestos y apertura de una aplicación ajena: el comunicador debe seguir visible.
3. PIN incorrecto o cancelación: conservar el bloqueo. PIN correcto: permitir administración y salida al sistema.
4. Volver al niño: restaurar según su preferencia. Desactivar, guardar, volver y comprobar que Inicio vuelve a funcionar.
5. Cambiar entre dos perfiles con preferencias distintas y reiniciar la aplicación: comprobar persistencia y recuperación adulta.
6. En dispositivo personal, aceptar y cancelar la fijación; comprobar aviso y ausencia de solicitudes repetidas.
7. Comprobar TalkBack, teclado del PIN, volumen, bloqueo de pantalla y comodidad individual en el equipo final.

Fuentes: [Lock Task de Android](https://developer.android.com/work/dpc/dedicated-devices/lock-task-mode) y [preparación de dispositivos dedicados](https://developer.android.com/work/dpc/dedicated-devices/cookbook).
