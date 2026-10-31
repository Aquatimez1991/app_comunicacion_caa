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
   - Pin de Seguridad
   - Nombre del Tutor

4. **PerfilNino**
   - Id: Autoincremental
   - Nombre
   - Comida Favorita
   - Actividad Favorita
   - Voz Femenina (bool)
   - Color de Avatar (Hex)
   - Id del Tablero Principal (`tableroPrincipalId`)
