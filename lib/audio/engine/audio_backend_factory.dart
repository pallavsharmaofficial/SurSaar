import 'audio_backend.dart';
import 'native_audio_backend.dart'
    if (dart.library.js_interop) 'web_audio_backend.dart'
    as platform;

/// The sound engine for this platform.
AudioBackend createAudioBackend() => platform.createPlatformAudioBackend();
