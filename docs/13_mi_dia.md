# Mi día

Agenda con pictogramas: qué toca ahora, qué viene después y «Terminé» para pasar a lo siguiente.

## Para el niño

El botón **Mi día** aparece arriba en el comunicador cuando un adulto ha preparado al menos un día. Sustituye al tablero, no a los apoyos: Ayuda, No quiero, Descanso y Detener voz siguen en el mismo sitio, y volver al tablero conserva la frase.

- **Terminé** marca la actividad y dice lo que viene: «Terminé. Ahora, Desayunar». Un segundo toque en menos de un segundo no cuenta, para no saltarse una actividad.
- **Deshacer** vuelve a la anterior, tantas veces como haga falta.
- Tocar una imagen la dice.
- Lo que hoy no toca se ve tachado, con «Hoy no». Lo añadido se marca «Nuevo hoy».

Cada actividad usa la imagen, el nombre y la [voz familiar](12_fotos_y_voces.md) que ya tiene en su tablero. Si no está en él, usa el símbolo incluido.

## Para el adulto

**Acceso de adulto → Mi día.** Entrando con el candado desde «Mi día», se abre directamente en esa pestaña.

- **Empezar con un ejemplo** prepara un día de colegio (lunes a viernes) y un fin de semana, para corregirlos. También se puede empezar en blanco.
- **Hoy**: «Hoy no», «Toca ahora», cambiar el orden y «Añadir solo hoy». Al día siguiente todo vuelve a ser como siempre.
- **Cómo lo ve**: «Ahora y después», dos imágenes grandes, o «Todo el día», en orden.
- **Los días de siempre**: nombre, días de la semana y actividades. Cada día de la semana tiene un solo día preparado; al marcarlo en uno se quita del otro.
- Si falta una actividad, se añade antes en Tablero, con su foto.

Los cambios se guardan al momento.

## Decisiones que conviene mantener

- Sin horas, avisos ni cuenta atrás: el día avanza cuando el niño termina, no cuando lo dice un reloj.
- Sin premios ni registro. Solo se guarda por dónde va hoy, y se descarta al cambiar la fecha.
- «Hoy no» tacha en lugar de quitar: que algo esperado desaparezca sin explicación es lo que más desconcierta.
- Un fallo al leer los días nunca impide abrir el comunicador; simplemente no aparece el botón.

## Archivos

`day_plans/<id>.json`, uno por perfil, en el espacio privado de la aplicación. Comparte con las preferencias la escritura ordenada y la versión anterior de respaldo (`ProfileJsonStore`). No está dentro de las preferencias porque el comunicador las reescribe al abrir cada tablero.

Una actividad guarda su nombre, el ID de su pictograma y su símbolo incluido, en ese orden de respaldo. Al retirar un pictograma del tablero se desvincula antes de borrarlo: Isar puede dar el mismo ID a otro.

Los días preparados van en la [copia de seguridad](11_copia_y_recuperacion.md), sin el estado de hoy.
