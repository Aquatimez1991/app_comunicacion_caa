import 'package:flutter/material.dart';
import '../../../../core/audio/audio_service.dart';
import '../../../../core/database/models/perfil_nino.dart';
import '../../../../core/preferences/profile_settings.dart';
import '../../../../core/preferences/profile_settings_store.dart';
import '../../../../shared/models/pictograma.dart';
import '../../../communicator/presentation/widgets/boton_pictograma.dart';
import 'board_lock_preference.dart';
import '../../../voice_lab/voice_sample_service.dart';
import '../../../voice_lab/voice_sample_screen.dart';

class ProfilePreferencesPanel extends StatefulWidget {
  final PerfilNino profile;
  final Pictograma? preview;
  const ProfilePreferencesPanel({
    super.key,
    required this.profile,
    this.preview,
  });
  @override
  State<ProfilePreferencesPanel> createState() =>
      _ProfilePreferencesPanelState();
}

class _ProfilePreferencesPanelState extends State<ProfilePreferencesPanel> {
  ProfileSettings? _settings;
  List<Map<String, String>> _voices = [];
  String? _message;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final settings = await ProfileSettingsStore.instance.load(
        widget.profile.id,
      );
      if (mounted) setState(() => _settings = settings);
    } catch (_) {
      if (mounted) {
        setState(
          () => _message =
              'No se pudieron recuperar las preferencias. El tablero se conserva.',
        );
      }
    }
  }

  Future<void> _loadVoices() async {
    setState(() => _busy = true);
    try {
      final voices = await AudioService().availableVoices();
      if (mounted) {
        setState(() {
          _voices = voices;
          _message = voices.isEmpty
              ? 'No se encontraron voces en español en este motor.'
              : null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _message = 'No se pudieron consultar las voces del dispositivo.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final latest = await ProfileSettingsStore.instance.load(
        widget.profile.id,
      );
      await ProfileSettingsStore.instance.save(
        widget.profile.id,
        _settings!.copyWith(boardOrders: latest.boardOrders),
      );
      if (mounted) {
        setState(() => _message = 'Preferencias guardadas para este perfil.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'No se pudieron guardar. Puedes reintentar.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    AudioService().detenerOracion();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settings;
    if (settings == null) {
      return Center(
        child: _message == null
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_message!),
                    TextButton(
                      onPressed: _load,
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
      );
    }
    final voiceKey = '${settings.voiceName}|${settings.voiceLocale}';
    final voiceOptions = {
      for (final v in _voices) '${v['name']}|${v['locale']}': v,
    };
    if (settings.voiceName != null && !voiceOptions.containsKey(voiceKey)) {
      voiceOptions[voiceKey] = {
        'name': settings.voiceName!,
        'locale': settings.voiceLocale ?? 'es-ES',
      };
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Preferencias de ${widget.profile.nombre}',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        const Text(
          'Previsualiza los cambios. Guardar no cambia el vocabulario ni su orden. '
          'Para volver a los valores guardados usa Revertir.',
        ),
        const SizedBox(height: 16),
        BoardLockPreference(
          enabled: settings.lockOnBoard,
          onChanged: _busy
              ? null
              : (value) => setState(
                  () => _settings = settings.copyWith(lockOnBoard: value),
                ),
        ),
        const SizedBox(height: 16),
        if (voiceLabEnabled) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.science_outlined),
            title: const Text('Prueba experimental de voz'),
            subtitle: const Text(
              'Condiciones, autorización del padre y grabación local.',
            ),
            onTap: _busy
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          VoiceSampleScreen(profileId: widget.profile.id),
                    ),
                  ),
          ),
          const SizedBox(height: 16),
        ],
        DropdownButtonFormField<CommunicationMode>(
          key: ValueKey(settings.mode),
          initialValue: settings.mode,
          decoration: const InputDecoration(labelText: 'Al tocar una palabra'),
          items: const [
            DropdownMenuItem(
              value: CommunicationMode.sentence,
              child: Text('Construir una frase'),
            ),
            DropdownMenuItem(
              value: CommunicationMode.direct,
              child: Text('Decir el mensaje directamente'),
            ),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() => _settings = settings.copyWith(mode: value));
            }
          },
        ),
        SwitchListTile(
          title: const Text('Leer cada palabra al añadirla'),
          subtitle: const Text('La acción Hablar continúa disponible.'),
          value: settings.echoWords,
          onChanged: settings.mode == CommunicationMode.direct
              ? null
              : (v) =>
                    setState(() => _settings = settings.copyWith(echoWords: v)),
        ),
        SwitchListTile(
          title: const Text('Efecto visual al tocar'),
          value: settings.motion,
          onChanged: (v) =>
              setState(() => _settings = settings.copyWith(motion: v)),
        ),
        SwitchListTile(
          title: const Text('Etiquetas en mayúsculas'),
          value: settings.uppercase,
          onChanged: (v) =>
              setState(() => _settings = settings.copyWith(uppercase: v)),
        ),
        Text('Tamaño de etiqueta: ${settings.labelSize.round()}'),
        Slider(
          value: settings.labelSize,
          min: 16,
          max: 32,
          divisions: 8,
          label: '${settings.labelSize.round()}',
          onChanged: (v) =>
              setState(() => _settings = settings.copyWith(labelSize: v)),
        ),
        SwitchListTile(
          title: const Text('Conservar columnas del diseño anterior'),
          subtitle: const Text(
            'Desactiva solo para elegir otra distribución; revisa ambos formatos antes de guardar.',
          ),
          value: settings.legacyLayout,
          onChanged: (v) =>
              setState(() => _settings = settings.copyWith(legacyLayout: v)),
        ),
        if (!settings.legacyLayout) ...[
          _columns(
            'Columnas en vertical',
            settings.portraitColumns,
            6,
            (v) => setState(
              () => _settings = settings.copyWith(portraitColumns: v),
            ),
          ),
          _columns(
            'Columnas en horizontal',
            settings.landscapeColumns,
            8,
            (v) => setState(
              () => _settings = settings.copyWith(landscapeColumns: v),
            ),
          ),
        ],
        if (widget.preview != null) ...[
          const SizedBox(height: 12),
          const Text('Vista previa de una casilla conocida'),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 220,
              height: 280,
              child: BotonPictograma(
                pictograma: widget.preview!,
                settings: settings,
                onPictogramaTap: (_) {},
              ),
            ),
          ),
        ],
        const Divider(height: 32),
        Text('Volumen de voz: ${(settings.voiceVolume * 10).round()} de 10'),
        Slider(
          value: settings.voiceVolume,
          min: 0,
          max: 1,
          divisions: 10,
          onChanged: (value) =>
              setState(() => _settings = settings.copyWith(voiceVolume: value)),
        ),
        if (settings.voiceVolume == 0)
          const Text(
            'La voz quedará silenciada por esta elección. Los mensajes seguirán visibles.',
          ),
        const Text('Velocidad de voz · comprueba el resultado con Probar voz'),
        Slider(
          value: settings.speechRate,
          min: .2,
          max: .8,
          divisions: 6,
          onChanged: (value) =>
              setState(() => _settings = settings.copyWith(speechRate: value)),
        ),
        OutlinedButton.icon(
          onPressed: _busy ? null : _loadVoices,
          icon: const Icon(Icons.record_voice_over_outlined),
          label: const Text('Consultar voces en español'),
        ),
        if (voiceOptions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: DropdownButtonFormField<String>(
              key: ValueKey(voiceKey),
              initialValue: settings.voiceName == null ? 'legacy' : voiceKey,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Voz del dispositivo',
              ),
              items: [
                DropdownMenuItem(
                  value: 'legacy',
                  child: Text(
                    settings.legacyVoice
                        ? 'Configuración de voz anterior'
                        : 'Voz predeterminada del motor',
                  ),
                ),
                ...voiceOptions.entries.map(
                  (e) => DropdownMenuItem(
                    value: e.key,
                    child: Text('${e.value['name']} (${e.value['locale']})'),
                  ),
                ),
              ],
              onChanged: (value) => setState(
                () => _settings = value == 'legacy'
                    ? settings.copyWith(clearVoice: true)
                    : settings.copyWith(
                        voiceName: voiceOptions[value]!['name'],
                        voiceLocale: voiceOptions[value]!['locale'],
                      ),
              ),
            ),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () async {
                      await AudioService().setConfig(
                        widget.profile,
                        voiceName: _settings!.voiceName,
                        voiceLocale: _settings!.voiceLocale,
                        preserveLegacyPitch: _settings!.legacyVoice,
                        volume: _settings!.voiceVolume,
                        rate: _settings!.speechRate,
                      );
                      await AudioService().playAudioFisico(
                        '',
                        textoTTS: 'Esta es mi voz para comunicarme',
                      );
                    },
              child: const Text('Probar voz'),
            ),
            TextButton(
              onPressed: AudioService().detenerOracion,
              child: const Text('Detener voz'),
            ),
          ],
        ),
        const Text(
          'Una voz puede necesitar datos del motor. Comprueba el modo avión en el dispositivo antes de depender de ella.',
        ),
        const SizedBox(height: 20),
        if (_message != null)
          Semantics(liveRegion: true, child: Text(_message!)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            FilledButton(
              onPressed: _busy ? null : _save,
              child: const Text('Guardar preferencias'),
            ),
            OutlinedButton(
              onPressed: _busy ? null : _load,
              child: const Text('Revertir'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _columns(
    String label,
    int value,
    int maximum,
    ValueChanged<int> changed,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: DropdownButtonFormField<int>(
      key: ValueKey('$label/$value'),
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        for (int n = 2; n <= maximum; n++)
          DropdownMenuItem(value: n, child: Text('$n')),
      ],
      onChanged: (v) {
        if (v != null) changed(v);
      },
    ),
  );
}
