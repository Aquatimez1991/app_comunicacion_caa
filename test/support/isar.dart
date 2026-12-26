import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'package:isar/isar.dart';
import 'package:app_comunicacion_caa/core/database/isar_repository.dart';
import 'package:app_comunicacion_caa/core/database/models/config_app.dart';
import 'package:app_comunicacion_caa/core/database/models/perfil_nino.dart';
import 'package:app_comunicacion_caa/shared/models/pictograma.dart';
import 'package:app_comunicacion_caa/shared/models/tablero.dart';

Future<void> initializeTestIsar() async {
  final config =
      jsonDecode(await File('.dart_tool/package_config.json').readAsString())
          as Map;
  final package = (config['packages'] as List).cast<Map>().firstWhere(
    (p) => p['name'] == 'isar_flutter_libs',
  );
  final path = Uri.parse('${package['rootUri']}/')
      .resolve(Platform.isWindows ? 'windows/isar.dll' : 'linux/libisar.so')
      .toFilePath();
  await Isar.initializeIsarCore(
    libraries: {Platform.isWindows ? Abi.windowsX64 : Abi.linuxX64: path},
  );
}

Future<IsarRepository> openTestRepository(
  Directory directory,
  String name,
) async => IsarRepository()
  ..isar = await Isar.open(
    [TableroSchema, PictogramaSchema, ConfigAppSchema, PerfilNinoSchema],
    directory: directory.path,
    name: name,
    inspector: false,
  );
