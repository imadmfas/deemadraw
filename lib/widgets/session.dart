import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../core/audio.dart';
import '../core/i18n.dart';
import '../core/store.dart';
import 'common.dart';

/// Counts drawing time, keeps the screen awake and offers a rest when the
/// parent has set a session length.
mixin DrawingSession<T extends StatefulWidget> on State<T> {
  static int _sinceRest = 0;
  Timer? _tick;
  bool _resting = false, _active = true;
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    _awake(true);
    _life = AppLifecycleListener(onHide: () => _active = false, onShow: () => _active = true);
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _second());
  }

  void _awake(bool on) => WakelockPlus.toggle(enable: on).catchError((_) {});

  void _second() {
    if (!_active || _resting) return;
    store.secondsDrawn++;
    _sinceRest++;
    final limit = store.sessionMinutes * 60;
    if (limit > 0 && _sinceRest >= limit) _rest();
  }

  Future<void> _rest() async {
    _resting = true;
    sound.say('rest');
    final go = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (c) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Dima(pose: 'sleep', height: 150),
                const SizedBox(height: 10),
                Text(t('وقت الراحة!', 'Time for a rest!'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                Text(
                  t('ارتاح عيونك شوية، ورسمتك محفوظة بمكانها.', 'Rest your eyes for a while. Your drawing will wait.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 17, height: 1.5),
                ),
                const SizedBox(height: 16),
                BigButton(text: t('أنهي الرسم الآن', 'Stop for now'), onTap: () => Navigator.pop(c, false)),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () async {
                    if (await parentGate(c) && c.mounted) Navigator.pop(c, true);
                  },
                  child: Text(t('وقت إضافي (وليّ الأمر)', 'More time (parents)')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    _sinceRest = 0;
    _resting = false;
    if (go == false && mounted) await Navigator.maybePop(context);
  }

  @override
  void dispose() {
    _tick?.cancel();
    _life.dispose();
    _awake(false);
    scheduleMicrotask(store.save); // it notifies listeners, which a closing tree cannot take
    super.dispose();
  }
}
