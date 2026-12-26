import 'profile_json_store.dart';
import 'profile_settings.dart';

/// Preferencias locales de cada perfil.
class ProfileSettingsStore extends ProfileJsonStore<ProfileSettings> {
  static final instance = ProfileSettingsStore();
  ProfileSettingsStore({super.directory});

  @override
  String get folderName => 'profile_settings';
  @override
  ProfileSettings get initial => const ProfileSettings();
  @override
  String get unreadable =>
      'No se pudieron recuperar las preferencias del perfil.';
  @override
  ProfileSettings decode(Map<String, dynamic> json) =>
      ProfileSettings.fromJson(json);
  @override
  Map<String, dynamic> encode(ProfileSettings value) => value.toJson();
}
