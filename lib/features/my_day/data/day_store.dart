import '../../../core/preferences/profile_json_store.dart';
import '../domain/day_agenda.dart';

/// Los días preparados de cada perfil.
class DayStore extends ProfileJsonStore<DayAgenda> {
  static final instance = DayStore();
  DayStore({super.directory});

  @override
  String get folderName => 'day_plans';
  @override
  DayAgenda get initial => const DayAgenda();
  @override
  String get unreadable => 'No se pudo recuperar «Mi día» de este perfil.';
  @override
  DayAgenda decode(Map<String, dynamic> json) => DayAgenda.fromJson(json);
  @override
  Map<String, dynamic> encode(DayAgenda value) => value.toJson();
}
