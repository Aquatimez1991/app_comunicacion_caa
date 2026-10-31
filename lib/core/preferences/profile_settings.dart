enum CommunicationMode { sentence, direct }

class ProfileSettings {
  final CommunicationMode mode;
  final bool echoWords;
  final bool motion;
  final bool uppercase;
  final bool lockOnBoard;
  final double labelSize;
  final double voiceVolume;
  final double speechRate;
  final int portraitColumns;
  final int landscapeColumns;
  final bool legacyLayout;
  final bool legacyVoice;
  final String? voiceName;
  final String? voiceLocale;
  final Map<int, List<int>> boardOrders;

  const ProfileSettings({
    this.mode = CommunicationMode.sentence,
    this.echoWords = true,
    this.motion = false,
    this.uppercase = true,
    this.lockOnBoard = true,
    this.labelSize = 18,
    this.voiceVolume = 1,
    this.speechRate = .5,
    this.portraitColumns = 3,
    this.landscapeColumns = 5,
    this.legacyLayout = true,
    this.legacyVoice = true,
    this.voiceName,
    this.voiceLocale,
    this.boardOrders = const {},
  });

  ProfileSettings copyWith({
    CommunicationMode? mode,
    bool? echoWords,
    bool? motion,
    bool? uppercase,
    bool? lockOnBoard,
    double? labelSize,
    double? voiceVolume,
    double? speechRate,
    int? portraitColumns,
    int? landscapeColumns,
    bool? legacyLayout,
    bool? legacyVoice,
    String? voiceName,
    String? voiceLocale,
    bool clearVoice = false,
    Map<int, List<int>>? boardOrders,
  }) => ProfileSettings(
    mode: mode ?? this.mode,
    echoWords: echoWords ?? this.echoWords,
    motion: motion ?? this.motion,
    uppercase: uppercase ?? this.uppercase,
    lockOnBoard: lockOnBoard ?? this.lockOnBoard,
    labelSize: labelSize ?? this.labelSize,
    voiceVolume: voiceVolume ?? this.voiceVolume,
    speechRate: speechRate ?? this.speechRate,
    portraitColumns: portraitColumns ?? this.portraitColumns,
    landscapeColumns: landscapeColumns ?? this.landscapeColumns,
    legacyLayout: legacyLayout ?? this.legacyLayout,
    legacyVoice: legacyVoice ?? this.legacyVoice,
    voiceName: clearVoice ? null : voiceName ?? this.voiceName,
    voiceLocale: clearVoice ? null : voiceLocale ?? this.voiceLocale,
    boardOrders: boardOrders ?? this.boardOrders,
  );

  Map<String, dynamic> toJson() => {
    'version': 1,
    'mode': mode.name,
    'echoWords': echoWords,
    'motion': motion,
    'uppercase': uppercase,
    'lockOnBoard': lockOnBoard,
    'labelSize': labelSize,
    'voiceVolume': voiceVolume,
    'speechRate': speechRate,
    'portraitColumns': portraitColumns,
    'landscapeColumns': landscapeColumns,
    'legacyLayout': legacyLayout,
    'legacyVoice': legacyVoice,
    'voiceName': voiceName,
    'voiceLocale': voiceLocale,
    'boardOrders': boardOrders.map((key, value) => MapEntry('$key', value)),
  };

  factory ProfileSettings.fromJson(Map<String, dynamic> json) {
    final orders = <int, List<int>>{};
    for (final entry in (json['boardOrders'] as Map? ?? {}).entries) {
      final id = int.tryParse(entry.key.toString());
      if (id != null && entry.value is List) {
        orders[id] = (entry.value as List).whereType<int>().toList();
      }
    }
    return ProfileSettings(
      mode: json['mode'] == 'direct'
          ? CommunicationMode.direct
          : CommunicationMode.sentence,
      echoWords: json['echoWords'] as bool? ?? true,
      motion: json['motion'] as bool? ?? false,
      uppercase: json['uppercase'] as bool? ?? true,
      lockOnBoard: json['lockOnBoard'] as bool? ?? true,
      labelSize: ((json['labelSize'] as num?)?.toDouble() ?? 18).clamp(16, 32),
      voiceVolume: ((json['voiceVolume'] as num?)?.toDouble() ?? 1).clamp(0, 1),
      speechRate: ((json['speechRate'] as num?)?.toDouble() ?? .5).clamp(
        .2,
        .8,
      ),
      portraitColumns: ((json['portraitColumns'] as int?) ?? 3).clamp(2, 6),
      landscapeColumns: ((json['landscapeColumns'] as int?) ?? 5).clamp(2, 8),
      legacyLayout: json['legacyLayout'] as bool? ?? true,
      legacyVoice: json['legacyVoice'] as bool? ?? true,
      voiceName: json['voiceName'] as String?,
      voiceLocale: json['voiceLocale'] as String?,
      boardOrders: orders,
    );
  }
}
