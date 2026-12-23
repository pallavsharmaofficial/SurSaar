import 'package:equatable/equatable.dart';

import 'pitch.dart';
import 'sa_setting.dart';
import 'swara.dart';

/// Which theory vocabulary leads. It decides which name comes first; it never
/// hides the other one.
enum MusicSystem {
  western,
  classical;

  static MusicSystem parse(Object? raw) =>
      raw == 'classical' ? MusicSystem.classical : MusicSystem.western;
}

/// Everything a practice tool needs to know about the musician's frame of
/// reference: which system leads, where Sa is, and what A4 is.
class MusicContext extends Equatable {
  const MusicContext({
    this.system = MusicSystem.western,
    this.sa = SaSetting.standard,
    this.a4 = 440,
  });

  final MusicSystem system;
  final SaSetting sa;

  /// Concert pitch for A4 in Hz (Western reference).
  final double a4;

  bool get isClassical => system == MusicSystem.classical;

  /// The pitch the tuner and drone should treat as 'home'. In Western mode it
  /// is A4; in classical mode it is Sa.
  double get referenceHz => isClassical ? sa.hz(a4: a4) : a4;

  /// Both names for [pitchClass]: Western (`D`) and swara (`Sa`).
  NoteName nameOf(int pitchClass, {bool devanagari = false}) => NoteName(
    western: Pitch.name(pitchClass),
    swara: sa.swaraOf(pitchClass).label(devanagariScript: devanagari),
    classicalLeads: isClassical,
  );

  MusicContext copyWith({MusicSystem? system, SaSetting? sa, double? a4}) =>
      MusicContext(
        system: system ?? this.system,
        sa: sa ?? this.sa,
        a4: a4 ?? this.a4,
      );

  @override
  List<Object?> get props => <Object?>[system, sa, a4];
}

/// A note with both names. [primary] is the one that leads in the current
/// system and [secondary] is shown beside it where there is room.
class NoteName extends Equatable {
  const NoteName({
    required this.western,
    required this.swara,
    required this.classicalLeads,
  });

  final String western;
  final String swara;
  final bool classicalLeads;

  String get primary => classicalLeads ? swara : western;
  String get secondary => classicalLeads ? western : swara;

  @override
  List<Object?> get props => <Object?>[western, swara, classicalLeads];
}

/// Convenience: the swara for [pitchClass] at the context's Sa.
Swara swaraAt(MusicContext context, int pitchClass) =>
    context.sa.swaraOf(pitchClass);
