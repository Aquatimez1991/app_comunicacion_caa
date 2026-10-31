import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../../shared/models/tablero.dart';
import '../../shared/models/pictograma.dart';
import 'models/config_app.dart';
import 'models/perfil_nino.dart';

class IsarRepository {
  late Isar isar;

  Future<Tablero?> obtenerTablero(int id) => isar.tableros.get(id);

  Future<List<Tablero>> obtenerTablerosDelPerfil(PerfilNino perfil) async {
    final profiles = await obtenerPerfiles();
    final otherRoots = profiles
        .where((p) => p.id != perfil.id)
        .map((p) => p.tableroPrincipalId)
        .toSet();
    final foreign = <int>{};
    final foreignPending = otherRoots.toList();
    while (foreignPending.isNotEmpty) {
      final id = foreignPending.removeLast();
      if (id == -1 || id == perfil.tableroPrincipalId || !foreign.add(id)) {
        continue;
      }
      for (final pic in await obtenerPictogramasPorTablero(id)) {
        final destination = pic.abreTableroDestino.value;
        if (destination != null) foreignPending.add(destination.id);
      }
    }
    final visited = <int>{};
    final boards = <Tablero>[];
    final pending = [perfil.tableroPrincipalId];
    while (pending.isNotEmpty) {
      final id = pending.removeLast();
      if (id == -1 || foreign.contains(id) || !visited.add(id)) continue;
      final board = await obtenerTablero(id);
      if (board == null) continue;
      boards.add(board);
      for (final pic in await obtenerPictogramasPorTablero(id)) {
        final destination = pic.abreTableroDestino.value;
        if (destination != null) pending.add(destination.id);
      }
    }
    return boards;
  }

  /// 1. Inicializar Isar abriendo los esquemas generados
  Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    isar = await Isar.open([
      TableroSchema,
      PictogramaSchema,
      ConfigAppSchema,
      PerfilNinoSchema,
    ], directory: dir.path);
  }

  /// 2. Obtener el Tablero Principal. Si no existe, se crea por defecto.
  Future<Tablero> obtenerTableroPrincipal() async {
    var tablero = await isar.tableros
        .filter()
        .esPrincipalEqualTo(true)
        .findFirst();

    if (tablero == null) {
      tablero = Tablero()
        ..nombre = 'Principal'
        ..esPrincipal = true
        ..cantidadColumnas = 3;

      await isar.writeTxn(() async {
        await isar.tableros.put(tablero!);
      });
    }

    return tablero;
  }

  /// 3. Obtener la lista de pictogramas asociados a un tablero, ordenados por posicionIndice
  Future<List<Pictograma>> obtenerPictogramasPorTablero(int idTablero) async {
    final pics = await isar.pictogramas
        .filter()
        .tableroPadre((q) => q.idEqualTo(idTablero))
        .sortByPosicionIndice()
        .findAll();

    for (var pic in pics) {
      // Cargar relaciones de carpetas
      await pic.abreTableroDestino.load();

      // Integridad de Archivos Físicos (Anti-Crash)
      if (pic.rutaImagenLocal.isNotEmpty &&
          !await File(pic.rutaImagenLocal).exists()) {
        pic.rutaImagenLocal =
            ''; // Fuerza al UI a mostrar el ícono de "Falta Imagen"
      }
      if (pic.rutaAudioLocal.isNotEmpty &&
          !await File(pic.rutaAudioLocal).exists()) {
        pic.rutaAudioLocal = ''; // Evita crasheo del audioplayer
      }
    }

    return pics;
  }

  /// 4. Guardar un nuevo pictograma y asociarlo a un Tablero Padre (y opcionalmente a un destino)
  Future<void> guardarNuevoPictograma({
    required Tablero tableroPadre,
    required String texto,
    required String rutaImagenLocal,
    required String rutaAudioLocal,
    required int posicionIndice,
    String? colorFondoHex,
    Tablero? abreTableroDestino,
  }) async {
    final nuevoPictograma = Pictograma()
      ..texto = texto
      ..rutaImagenLocal = rutaImagenLocal
      ..rutaAudioLocal = rutaAudioLocal
      ..posicionIndice = posicionIndice
      ..colorFondoHex = colorFondoHex;

    await isar.writeTxn(() async {
      // 1. Guardamos el pictograma en Isar para que obtenga un ID válido
      await isar.pictogramas.put(nuevoPictograma);

      // 2. Asignamos el tablero padre
      nuevoPictograma.tableroPadre.value = tableroPadre;
      await nuevoPictograma.tableroPadre.save();

      // 3. Si actúa como "carpeta", le asignamos el tablero de destino
      if (abreTableroDestino != null) {
        nuevoPictograma.abreTableroDestino.value = abreTableroDestino;
        await nuevoPictograma.abreTableroDestino.save();
      }
    });
  }

  /// 5. Obtener la Configuración Inicial
  Future<ConfigApp> obtenerConfigApp() async {
    var config = await isar.configApps.get(1);
    if (config == null) {
      config = ConfigApp();
      await isar.writeTxn(() async {
        await isar.configApps.put(config!);
      });
    }
    return config;
  }

  /// 6. Guardar Configuración
  Future<void> guardarConfigApp(ConfigApp config) async {
    await isar.writeTxn(() async {
      await isar.configApps.put(config);
    });
  }

  /// 7. Eliminar un Pictograma
  Future<void> eliminarPictograma(int idPictograma) async {
    await isar.writeTxn(() async {
      await isar.pictogramas.delete(idPictograma);
    });
  }

  /// 8. Obtener Perfiles
  Future<List<PerfilNino>> obtenerPerfiles() async {
    return await isar.perfilNinos.where().findAll();
  }

  /// 9. Crear Perfil con su propio Tablero
  Future<PerfilNino> crearPerfil(
    String nombre,
    String? comida,
    String? actividad,
    bool vozFemenina,
    String avatarHex, {
    ConfigApp? config,
  }) async {
    final nuevoTablero = Tablero()
      ..nombre = 'Principal de $nombre'
      ..esPrincipal = false
      ..cantidadColumnas = 3;

    final nuevoPerfil = PerfilNino()
      ..nombre = nombre
      ..comidaFavorita = comida
      ..actividadFavorita = actividad
      ..vozFemenina = vozFemenina
      ..avatarHexColor = avatarHex;

    await isar.writeTxn(() async {
      await isar.tableros.put(nuevoTablero);
      nuevoPerfil.tableroPrincipalId = nuevoTablero.id;
      await isar.perfilNinos.put(nuevoPerfil);
      if (config != null) await isar.configApps.put(config);
    });

    return nuevoPerfil;
  }

  /// 10. Eliminar Perfil y su tablero/pictogramas
  Future<void> eliminarPerfil(int idPerfil) async {
    final perfil = await isar.perfilNinos.get(idPerfil);
    if (perfil != null) {
      final idTablero = perfil.tableroPrincipalId;

      await isar.writeTxn(() async {
        if (idTablero != -1) {
          final pics = await isar.pictogramas
              .filter()
              .tableroPadre((q) => q.idEqualTo(idTablero))
              .findAll();
          for (var p in pics) {
            await isar.pictogramas.delete(p.id);
          }
          await isar.tableros.delete(idTablero);
        }
        await isar.perfilNinos.delete(idPerfil);
      });
    }
  }

  /// 11. Migrar datos antiguos a Multi-Perfil
  Future<void> migrarDatosAntiguos() async {
    final config = await obtenerConfigApp();
    if (config.nombreNino != null && config.nombreNino!.isNotEmpty) {
      final perfiles = await obtenerPerfiles();
      if (perfiles.isEmpty) {
        final perfil = PerfilNino()
          ..nombre = config.nombreNino!
          ..comidaFavorita = config.comidaFavorita
          ..actividadFavorita = config.actividadFavorita
          ..vozFemenina = config.vozFemenina
          ..avatarHexColor = '#A9DDF9';

        final tableroPrincipalViejo = await obtenerTableroPrincipal();

        await isar.writeTxn(() async {
          perfil.tableroPrincipalId = tableroPrincipalViejo.id;
          await isar.perfilNinos.put(perfil);

          // Marcar como migrado
          config.nombreNino = null;
          await isar.configApps.put(config);
        });
      }
    }
  }

  /// 12. Crear un tablero secundario (carpeta)
  Future<Tablero> crearTableroSecundario(String nombre) async {
    final nuevoTablero = Tablero()
      ..nombre = nombre
      ..esPrincipal = false
      ..cantidadColumnas = 3;

    await isar.writeTxn(() async {
      await isar.tableros.put(nuevoTablero);
    });

    return nuevoTablero;
  }
}
