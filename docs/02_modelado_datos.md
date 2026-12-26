# Modelado de Datos (Isar)

## Reglas de Negocio
- La base de datos es orientada a objetos (NoSQL) con Isar.
- **NO** se guardan binarios ni base64 en la base de datos.
- Se guardan las **RUTAS absolutas físicas** de los archivos locales en el almacenamiento seguro.

## Colecciones
1. **Tablero**
   - Id: Autoincremental
   - Nombre
   - Es Principal (bool)
   - Cantidad Columnas
   - Relación Inversa (Backlink) a los Pictogramas contenidos.

2. **Pictograma**
   - Id: Autoincremental
   - Texto
   - Ruta de Imagen Local (.png)
   - Ruta de Audio Local (.mp3)
   - Posición de Índice
   - Color de fondo (Hex)
   - Relación IsarLink a su Tablero Padre.
   - Relación IsarLink a un Tablero Destino (si es carpeta).

3. **ConfigApp**
   - Id: 1 (Única instancia)
   - El PIN se guarda mediante `SecurityService` en `flutter_secure_storage`, separado de Isar.
   - Nombre del Tutor

4. **PerfilNino**
   - Id: Autoincremental
   - Nombre
   - Comida Favorita
   - Actividad Favorita
   - Voz Femenina (bool)
   - Color de Avatar (Hex)
   - Id del Tablero Principal (`tableroPrincipalId`)

## Preferencias y posiciones

`ProfileSettingsStore` conserva un archivo `profile_settings/<id>.json` por perfil dentro del directorio privado. Incluye modalidad de comunicación, eco de palabras, texto, movimiento, columnas por formato, voz, volumen, velocidad y listas ordenadas de IDs por tablero. No guarda el contenido de las frases ni un historial de uso.

Al abrir un tablero antiguo se reproduce una vez el orden por color que mostraba el comunicador anterior y se conserva por ID. Los nuevos símbolos se añaden al final. Retirar uno deja su espacio reservado; cambiar el color no mueve las casillas. Solo una acción explícita de administración cambia el orden.

Las escrituras de preferencias se serializan y guardan una copia anterior. Un archivo corrupto intenta recuperarse de esa copia. Los días de [«Mi día»](13_mi_dia.md) se guardan igual, en `day_plans/<id>.json`. Los tableros se recorren desde la raíz del perfil; se excluyen raíces y descendientes alcanzables desde otros perfiles ante enlaces incoherentes. No existe fallback hacia un tablero global en el comunicador.

La instalación de una plantilla no sustituye símbolos existentes con la misma etiqueta normalizada. Las carpetas con conflictos se notifican y se conservan. Los recursos y etiquetas concretos deben revisarse con la persona usuaria.
