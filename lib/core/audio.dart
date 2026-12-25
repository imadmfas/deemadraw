import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'store.dart';

/// Bundled voice lines and sound effects. Failures are silent by design: a
/// missing audio device must never stop a child from drawing.
class Sound {
  AudioPlayer? _voice, _fx;
  var _turn = 0;

  Future<void> _play(AudioPlayer p, String asset) async {
    try {
      await p.stop();
      await p.play(AssetSource(asset));
    } catch (e) {
      debugPrint('sound $asset: $e');
    }
  }

  AudioPlayer _make() => AudioPlayer()
    ..setReleaseMode(ReleaseMode.stop)
    ..setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build()).catchError((_) {});

  Future<void> say(String key) async {
    if (!store.voice || !store.isArabic) return;
    _turn++;
    await _play(_voice ??= _make(), 'audio/${store.iraqi ? 'iq' : 'fs'}/$key.mp3');
  }

  /// Uses the personal version of a line when the child is Dima.
  Future<void> sayName(String key) => say(store.isDima ? '${key}_dima' : key);

  void praise() {
    _turn++;
    switch (_turn % 5) {
      case 0:
        sayName('praise1');
      case 1:
        say('praise2');
      case 2:
        say('praise3');
      case 3:
        sayName('praise2');
      default:
        say('praise1');
    }
  }

  void fx(String key) {
    if (store.sounds) _play(_fx ??= _make(), 'audio/fx/$key.mp3');
  }

  void hush() {
    _voice?.stop().catchError((_) {});
  }
}

final sound = Sound();
