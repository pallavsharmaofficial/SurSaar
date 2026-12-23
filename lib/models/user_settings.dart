import 'package:equatable/equatable.dart';

import '../music/music_context.dart';
import '../music/sa_setting.dart';
import 'coaching_mode.dart';

/// What the learner plays. Decides which defaults the home screen leads with.
enum Instrument {
  guitar,
  voice,
  both;

  static Instrument parse(Object? raw) => Instrument.values.firstWhere(
    (i) => i.name == raw,
    orElse: () => Instrument.guitar,
  );
}

/// The look. [stage] is a black, amber, low glare theme for a dim room.
enum ThemeChoice {
  dark,
  light,
  stage;

  static ThemeChoice parse(Object? raw) => ThemeChoice.values.firstWhere(
    (t) => t.name == raw,
    orElse: () => ThemeChoice.dark,
  );
}

/// The last thing the learner was doing, so Home can offer to resume it.
class LastActivity extends Equatable {
  const LastActivity({required this.location, required this.at});

  /// An app route such as `/practice/song/kabira` or `/tuner`.
  final String location;
  final DateTime at;

  Map<String, dynamic> toMap() => <String, dynamic>{
    'location': location,
    'at': at.toUtc().toIso8601String(),
  };

  static LastActivity? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final location = raw['location'];
    final at = DateTime.tryParse('${raw['at']}');
    if (location is! String || location.isEmpty || at == null) return null;
    return LastActivity(location: location, at: at);
  }

  @override
  List<Object?> get props => <Object?>[location, at];
}

/// Learner preferences that shape the AI teacher session.
class UserSettings extends Equatable {
  const UserSettings({
    this.leftHanded = false,
    this.mirrorCamera = true,
    this.metronomeEnabled = true,
    this.defaultBpm = 80,
    this.showHandOverlay = true,
    this.coachingMode = CoachingMode.learn,
    this.voiceEnabled = true,
    this.onboardingSeen = false,
    this.showHandSkeleton = true,
    this.showFingerGuides = true,
    this.showNeckGuide = true,
    this.showSoundField = true,
    this.showCoachMessages = true,
    this.showBeatDots = true,
    this.showStatusChips = true,
    this.musicSystem = MusicSystem.western,
    this.saPitchClass = 0,
    this.saOctave = SaSetting.defaultOctave,
    this.saChosen = false,
    this.a4Hz = 440,
    this.instrument = Instrument.guitar,
    this.themeChoice = ThemeChoice.dark,
    this.localeCode = 'system',
    this.lastActivity,
  });

  factory UserSettings.fromMap(Map<String, dynamic> map) => UserSettings(
    leftHanded: map['left_handed'] as bool? ?? false,
    mirrorCamera: map['mirror_camera'] as bool? ?? true,
    metronomeEnabled: map['metronome_enabled'] as bool? ?? true,
    defaultBpm: (map['default_bpm'] as num?)?.toInt() ?? 80,
    showHandOverlay: map['show_hand_overlay'] as bool? ?? true,
    coachingMode: CoachingMode.parse(map['coaching_mode'] as String?),
    voiceEnabled: map['voice_enabled'] as bool? ?? true,
    onboardingSeen: map['onboarding_seen'] as bool? ?? false,
    musicSystem: MusicSystem.parse(map['music_system']),
    saPitchClass:
        (((map['sa_pitch_class'] as num?)?.toInt() ?? 0) % 12 + 12) % 12,
    saOctave: ((map['sa_octave'] as num?)?.toInt() ?? SaSetting.defaultOctave)
        .clamp(SaSetting.minOctave, SaSetting.maxOctave),
    saChosen: map['sa_chosen'] as bool? ?? false,
    a4Hz: ((map['a4_hz'] as num?)?.toDouble() ?? 440).clamp(415, 466),
    instrument: Instrument.parse(map['instrument']),
    themeChoice: ThemeChoice.parse(map['theme_choice']),
    localeCode: _localeCodes.contains(map['locale_code'])
        ? map['locale_code'] as String
        : 'system',
    lastActivity: LastActivity.fromMap(map['last_activity']),
  );

  static const List<String> _localeCodes = <String>['system', 'en', 'hi'];

  final bool leftHanded;
  final bool mirrorCamera;

  /// Metronome clicks in play-along mode (learn mode is quiet by default).
  final bool metronomeEnabled;
  final int defaultBpm;
  final bool showHandOverlay;
  final CoachingMode coachingMode;

  /// Spoken coaching ("Now play C").
  final bool voiceEnabled;
  final bool onboardingSeen;

  // Which live elements are drawn over the camera.
  final bool showHandSkeleton;
  final bool showFingerGuides;
  final bool showNeckGuide;
  final bool showSoundField;
  final bool showCoachMessages;
  final bool showBeatDots;
  final bool showStatusChips;

  /// Which theory vocabulary leads: Western (C D E) or classical (Sa Re Ga).
  final MusicSystem musicSystem;

  /// Where Sa sits (pitch class 0..11, C = 0) and in which octave.
  final int saPitchClass;
  final int saOctave;

  /// True once the learner has told us their Sa (onboarding or the sheet).
  final bool saChosen;

  /// Concert pitch of A4 in Hz.
  final double a4Hz;
  final Instrument instrument;
  final ThemeChoice themeChoice;

  /// `system`, `en` or `hi`.
  final String localeCode;
  final LastActivity? lastActivity;

  SaSetting get sa => SaSetting(pitchClass: saPitchClass, octave: saOctave);

  /// The frame of reference handed to every practice tool.
  MusicContext get musicContext =>
      MusicContext(system: musicSystem, sa: sa, a4: a4Hz);

  Map<String, dynamic> toMap() => <String, dynamic>{
    'left_handed': leftHanded,
    'mirror_camera': mirrorCamera,
    'metronome_enabled': metronomeEnabled,
    'default_bpm': defaultBpm,
    'show_hand_overlay': showHandOverlay,
    'coaching_mode': coachingMode.name,
    'voice_enabled': voiceEnabled,
    'onboarding_seen': onboardingSeen,
    'music_system': musicSystem.name,
    'sa_pitch_class': saPitchClass,
    'sa_octave': saOctave,
    'sa_chosen': saChosen,
    'a4_hz': a4Hz,
    'instrument': instrument.name,
    'theme_choice': themeChoice.name,
    'locale_code': localeCode,
    'last_activity': lastActivity?.toMap(),
  };

  UserSettings copyWith({
    bool? leftHanded,
    bool? mirrorCamera,
    bool? metronomeEnabled,
    int? defaultBpm,
    bool? showHandOverlay,
    CoachingMode? coachingMode,
    bool? voiceEnabled,
    bool? onboardingSeen,
    bool? showHandSkeleton,
    bool? showFingerGuides,
    bool? showNeckGuide,
    bool? showSoundField,
    bool? showCoachMessages,
    bool? showBeatDots,
    bool? showStatusChips,
    MusicSystem? musicSystem,
    int? saPitchClass,
    int? saOctave,
    bool? saChosen,
    double? a4Hz,
    Instrument? instrument,
    ThemeChoice? themeChoice,
    String? localeCode,
    LastActivity? lastActivity,
  }) {
    return UserSettings(
      leftHanded: leftHanded ?? this.leftHanded,
      mirrorCamera: mirrorCamera ?? this.mirrorCamera,
      metronomeEnabled: metronomeEnabled ?? this.metronomeEnabled,
      defaultBpm: defaultBpm ?? this.defaultBpm,
      showHandOverlay: showHandOverlay ?? this.showHandOverlay,
      coachingMode: coachingMode ?? this.coachingMode,
      voiceEnabled: voiceEnabled ?? this.voiceEnabled,
      onboardingSeen: onboardingSeen ?? this.onboardingSeen,
      showHandSkeleton: showHandSkeleton ?? this.showHandSkeleton,
      showFingerGuides: showFingerGuides ?? this.showFingerGuides,
      showNeckGuide: showNeckGuide ?? this.showNeckGuide,
      showSoundField: showSoundField ?? this.showSoundField,
      showCoachMessages: showCoachMessages ?? this.showCoachMessages,
      showBeatDots: showBeatDots ?? this.showBeatDots,
      showStatusChips: showStatusChips ?? this.showStatusChips,
      musicSystem: musicSystem ?? this.musicSystem,
      saPitchClass: saPitchClass ?? this.saPitchClass,
      saOctave: saOctave ?? this.saOctave,
      saChosen: saChosen ?? this.saChosen,
      a4Hz: a4Hz ?? this.a4Hz,
      instrument: instrument ?? this.instrument,
      themeChoice: themeChoice ?? this.themeChoice,
      localeCode: localeCode ?? this.localeCode,
      lastActivity: lastActivity ?? this.lastActivity,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    leftHanded,
    mirrorCamera,
    metronomeEnabled,
    defaultBpm,
    showHandOverlay,
    coachingMode,
    voiceEnabled,
    onboardingSeen,
    musicSystem,
    saPitchClass,
    saOctave,
    saChosen,
    a4Hz,
    instrument,
    themeChoice,
    localeCode,
    lastActivity,
  ];
}
