import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Short, child-friendly cues. They complement visual cues; they never replace
/// an adult's supervision or spoken instructions.
enum SoundCue {
  start('开始练习：三声上行音'),
  step('换一步：轻轻一声提示'),
  finish('完成练习：明亮的上行小旋律'),
  stop('先停在这里：柔和的下行音');

  const SoundCue(this.description);

  final String description;
}

abstract class SoundService {
  Future<bool> play(SoundCue cue);
}

/// Android uses a tiny bundled SoundPool via a method channel. Other targets
/// and widget tests stay silent instead of throwing MissingPluginException.
class PlatformSoundService implements SoundService {
  const PlatformSoundService();

  static const _channel = MethodChannel('kidsfit/sound');

  @override
  Future<bool> play(SoundCue cue) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      final played = await _channel.invokeMethod<bool>('play', {
        'cue': cue.name,
      });
      return played ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

class SilentSoundService implements SoundService {
  const SilentSoundService();

  @override
  Future<bool> play(SoundCue cue) async => false;
}
