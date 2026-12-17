import 'package:flutter/widgets.dart';

import '../music/music_context.dart';
import '../music/practice_tool.dart';

/// Hindi and English text for the shell, dock, home and onboarding.
///
/// These live here rather than in the ARB files because the tool screens are
/// being written in parallel and both sides regenerate `lib/l10n`. When the
/// work lands they can move into the ARB files unchanged: every getter is one
/// key.
class PracticeStrings {
  const PracticeStrings._(this.hi);

  /// True for Hindi, false for English.
  final bool hi;

  static PracticeStrings of(BuildContext context) =>
      PracticeStrings._(Localizations.localeOf(context).languageCode == 'hi');

  static const PracticeStrings en = PracticeStrings._(false);
  static const PracticeStrings hindi = PracticeStrings._(true);

  String _t(String english, String hindi) => hi ? hindi : english;

  // Dock -------------------------------------------------------------------

  /// Short label under a dock button. Short on purpose: five buttons share a
  /// phone's width at 1.4x text.
  String dockLabel(PracticeToolId id, MusicSystem system) {
    switch (id) {
      case PracticeToolId.tuner:
        return _t('Tune', 'ट्यून');
      case PracticeToolId.metronome:
        return system == MusicSystem.classical
            ? _t('Taal', 'ताल')
            : _t('Beat', 'बीट');
      case PracticeToolId.tanpura:
        return _t('Tanpura', 'तानपुरा');
      case PracticeToolId.chords:
        return _t('Chords', 'कॉर्ड');
      case PracticeToolId.patterns:
        return _t('Strum', 'स्ट्रम');
    }
  }

  /// Full name for the running strip and tooltips.
  String toolName(PracticeToolId id, MusicSystem system) {
    switch (id) {
      case PracticeToolId.tuner:
        return _t('Tuner', 'ट्यूनर');
      case PracticeToolId.metronome:
        return system == MusicSystem.classical
            ? _t('Taal', 'ताल')
            : _t('Metronome', 'मेट्रोनोम');
      case PracticeToolId.tanpura:
        return _t('Tanpura', 'तानपुरा');
      case PracticeToolId.chords:
        return _t('Chords', 'कॉर्ड');
      case PracticeToolId.patterns:
        return _t('Strumming patterns', 'स्ट्रमिंग पैटर्न');
    }
  }

  String get practiceTools => _t('Practice tools', 'अभ्यास के औज़ार');
  String get running => _t('Running', 'चालू');
  String stopTool(String name) => _t('Stop $name', '$name बंद करें');
  String startTool(String name) => _t('Start $name', '$name चालू करें');
  String openTool(String name) => _t('Open $name', '$name खोलें');
  String get stopAll => _t('Stop all', 'सब बंद करें');
  String get toolComingSoon => _t(
    'This tool is on its way. The button in the dock already works.',
    'यह औज़ार जल्द आ रहा है। डॉक का बटन अभी से काम करता है।',
  );
  String get toolPlaceholderBody => _t(
    'Start and stop it from the dock below. It follows your Sa.',
    'नीचे डॉक से इसे चालू और बंद करें। यह आपके सा के साथ चलता है।',
  );

  // Music settings ---------------------------------------------------------

  String get yourMusic => _t('Your music', 'आपका संगीत');
  String get western => _t('Western', 'पश्चिमी');
  String get classical => _t('Classical', 'शास्त्रीय');
  String get westernSub => _t('C D E · A = 440', 'सी डी ई · ए = 440');
  String get classicalSub => _t('Sa Re Ga · your Sa', 'सा रे ग · आपका सा');
  String get notesLead => _t('Notes lead with', 'नोट्स का नाम');
  String get leadHint => _t(
    'Both names are always shown where there is room. This picks which comes first.',
    'जहाँ जगह हो वहाँ दोनों नाम दिखते हैं। यह चुनता है कि पहले कौन-सा आए।',
  );
  String get yourSa => _t('Your Sa', 'आपका सा');
  String get saExplain => _t(
    'Sa is where your voice sits. The tanpura, tuner and note labels all follow it.',
    'सा वहाँ है जहाँ आपकी आवाज़ बैठती है। तानपुरा, ट्यूनर और नोट के नाम इसी के साथ चलते हैं।',
  );
  String saValue(String name, int hz) =>
      _t('Sa = $name  ·  $hz Hz', 'सा = $name  ·  $hz हर्ट्ज़');
  String get saDown => _t('Sa down one semitone', 'सा एक स्वर नीचे');
  String get saUp => _t('Sa up one semitone', 'सा एक स्वर ऊपर');
  String get octaveLow => _t('Low', 'मंद्र');
  String get octaveMid => _t('Mid', 'मध्य');
  String get octaveHigh => _t('High', 'तार');
  String get octaveLabel => _t('Voice range', 'आवाज़ का सप्तक');
  String saChip(String name) => _t('Sa $name', 'सा $name');
  String pickSaName(String name) =>
      _t('Set Sa to $name', 'सा को $name पर रखें');
  String get a4Label => _t('A4 reference', 'ए4 संदर्भ');
  String get instrument => _t('You play', 'आप बजाते हैं');
  String get guitar => _t('Guitar', 'गिटार');
  String get voice => _t('Voice', 'गायन');
  String get both => _t('Both', 'दोनों');
  String get look => _t('Look', 'रंग-रूप');
  String get darkLook => _t('Dark', 'गहरा');
  String get lightLook => _t('Light', 'हल्का');
  String get stageLook => _t('Stage', 'स्टेज');
  String get stageHint => _t(
    'Pure black and amber for a dim room.',
    'कम रोशनी वाले कमरे के लिए काला और सुनहरा।',
  );
  String get languageLabel => _t('Language', 'भाषा');
  String get languageAuto => _t('Auto', 'अपने-आप');
  String get done => _t('Done', 'हो गया');
  String get openMusicSettings => _t('Music settings', 'संगीत सेटिंग');
  String get switchSystem =>
      _t('Switch Western or classical', 'पश्चिमी या शास्त्रीय बदलें');

  // Shell / nav ------------------------------------------------------------

  String get appName => 'SurSaar';

  // Home -------------------------------------------------------------------

  String get homeContinue =>
      _t('Pick up where you left off', 'जहाँ छोड़ा था वहीं से');
  String get homeContinueButton => _t('Continue', 'जारी रखें');
  String get homeStartTitle =>
      _t('Start with one chord', 'एक कॉर्ड से शुरू करें');
  String get homeStartBody => _t(
    'Em needs two fingers. Hold the guitar and press the button.',
    'Em में बस दो उँगलियाँ लगती हैं। गिटार पकड़ें और बटन दबाएँ।',
  );
  String get homeStartButton => _t('Play Em', 'Em बजाएँ');
  String get homeSaPromptTitle => _t('Set your Sa', 'अपना सा चुनें');
  String get homeSaPromptBody => _t(
    'One tap and the tanpura, tuner and note names match your voice.',
    'एक टैप में तानपुरा, ट्यूनर और नोट के नाम आपकी आवाज़ से मिल जाते हैं।',
  );
  String get homeSaPromptButton => _t('Choose Sa', 'सा चुनें');
  String get homeScaleTitle => _t('Notes in your key', 'आपके सुर के नोट');
  String get homeToolsTitle => _t('Practice tools', 'अभ्यास के औज़ार');
  String scaleHeading(String key, String scale) =>
      _t('$key $scale', '$key $scale');
  String get scaleWestern => _t('Scales', 'स्केल');
  String get scaleClassical => _t('Thaat and raga', 'थाट और राग');
  String get rootLabelWestern => _t('Key', 'सुर');
  String get aroha => _t('Aroha', 'आरोह');
  String get avaroha => _t('Avaroha', 'अवरोह');
  String get homeMoreTitle =>
      _t('Find a song to play', 'बजाने के लिए गाना खोजें');
  String get searchSongs => _t('Search songs', 'गाने खोजें');
  String get greetingMorning => _t('Good morning', 'सुप्रभात');
  String get greetingAfternoon => _t('Good afternoon', 'नमस्कार');
  String get greetingEvening => _t('Good evening', 'शुभ संध्या');

  /// What the resume card says it will reopen.
  String resumeKind(String kind) {
    switch (kind) {
      case 'song':
        return _t('Song', 'गाना');
      case 'lesson':
        return _t('Lesson', 'पाठ');
      case 'course':
        return _t('Course', 'कोर्स');
      case 'practice':
        return _t('Practice', 'अभ्यास');
      case 'tutor':
        return _t('Tutor', 'शिक्षक');
      case 'library':
        return _t('Library', 'संग्रह');
      default:
        return _t('Tool', 'औज़ार');
    }
  }

  String agoMinutes(int m) => m < 1
      ? _t('just now', 'अभी')
      : m < 60
      ? _t('$m min ago', '$m मिनट पहले')
      : m < 60 * 24
      ? _t('${m ~/ 60} h ago', '${m ~/ 60} घंटे पहले')
      : _t('${m ~/ (60 * 24)} d ago', '${m ~/ (60 * 24)} दिन पहले');

  // Onboarding -------------------------------------------------------------

  String get skip => _t('Skip', 'छोड़ें');
  String get next => _t('Next', 'आगे');
  String get back => _t('Back', 'पीछे');
  String get finish => _t('Start playing', 'बजाना शुरू करें');
  String stepOf(int n, int total) => _t('Step $n of $total', 'चरण $n / $total');
  String get q1Title => _t('What do you play?', 'आप क्या बजाते हैं?');
  String get q1Body => _t(
    'We set the tools for it. You can change this any time.',
    'हम उसी के हिसाब से औज़ार रखेंगे। इसे कभी भी बदल सकते हैं।',
  );
  String get q2Title =>
      _t('Which music do you lean towards?', 'आपका झुकाव किस संगीत की ओर है?');
  String get q2Body => _t(
    'This only decides which names come first. You will see both.',
    'यह सिर्फ़ तय करता है कि कौन-सा नाम पहले आए। दोनों दिखेंगे।',
  );
  String get q3Title => _t('Where is your Sa?', 'आपका सा कहाँ है?');
  String get q3Body => _t(
    'Hum a note that feels easy to hold, then tap the nearest one. Not sure? Pick C and change it later.',
    'कोई आसान सुर गुनगुनाएँ और सबसे पास वाला चुनें। पक्का नहीं? C चुनें, बाद में बदलें।',
  );
}
