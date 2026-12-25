import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/audio.dart';
import '../core/i18n.dart';
import '../core/store.dart';
import '../engine/drawing.dart';
import '../engine/library.dart';
import '../engine/photo_tools.dart';
import '../widgets/common.dart';

/// Shows the photographed drawing, saves it and hands out the rewards.
/// Pops true when the child wants to go on drawing instead.
class FinishScreen extends StatefulWidget {
  const FinishScreen({super.key, required this.info, this.photo, this.daily = false});
  final DrawingInfo info;
  final Uint8List? photo;
  final bool daily;
  @override
  State<FinishScreen> createState() => _FinishScreenState();
}

class _FinishScreenState extends State<FinishScreen> {
  FinishedPhoto? _shots;
  bool _working = false, _page = true;
  Reward? _reward;

  @override
  void initState() {
    super.initState();
    if (widget.photo == null) {
      // After this frame: counting the drawing notifies the whole app.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _reward = _complete());
      });
    } else {
      _working = true;
      compute(finishPhoto, widget.photo!)
          .then((r) {
            if (mounted) {
              setState(() {
                _shots = r;
                _working = false;
              });
            }
          })
          .catchError((Object e) {
            debugPrint('finish: $e');
            if (mounted) setState(() => _working = false);
          });
    }
  }

  Reward _complete() {
    final r = store.complete(widget.info, isDaily: widget.daily, library: library.all);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      sound.fx('tada');
      Future.delayed(const Duration(milliseconds: 1300), () {
        if (mounted) r.badges.isNotEmpty ? sound.say('badge') : sound.sayName('done');
      });
    });
    return r;
  }

  Uint8List? get _picture => (_page ? _shots?.page : null) ?? _shots?.full ?? widget.photo;

  Future<void> _save() async {
    setState(() => _working = true);
    try {
      await store.addArtwork(_picture!, t(widget.info.ar, widget.info.en), 'paper');
    } catch (e) {
      debugPrint('save: $e');
      if (mounted) toast(context, t('تعذر حفظ الصورة. قد تكون الذاكرة ممتلئة.', 'Could not save the picture. Storage may be full.'));
    }
    if (mounted) {
      setState(() {
        _working = false;
        _reward = _complete();
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_working,
    child: Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: _reward != null
                      ? RewardView(_reward!, picture: _picture)
                      : widget.photo == null
                      ? const SizedBox()
                      : _review(),
                ),
              ),
            ),
          ),
          if (_reward != null) const Positioned.fill(child: Confetti()),
        ],
      ),
    ),
  );

  Widget _review() => Column(
    children: [
      Text(t('ما أجمل رسمتك!', 'What a lovely drawing!'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
      const SizedBox(height: 14),
      ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .5, minHeight: 200),
          child: _working ? const Center(child: CircularProgressIndicator()) : Image.memory(_picture!, fit: BoxFit.contain, gaplessPlayback: true),
        ),
      ),
      const SizedBox(height: 12),
      if (_shots?.page != null)
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: true, icon: const Icon(Icons.crop_rounded), label: Text(t('الورقة فقط', 'Paper only'))),
            ButtonSegment(value: false, icon: const Icon(Icons.image_rounded), label: Text(t('الصورة كاملة', 'Whole photo'))),
          ],
          selected: {_page},
          onSelectionChanged: (s) => setState(() => _page = s.first),
        ),
      const SizedBox(height: 18),
      BigButton(icon: Icons.favorite_rounded, text: t('احفظها في ألبومي', 'Save to my album'), color: const Color(0xFFDB2777), onTap: _working ? null : _save),
      const SizedBox(height: 10),
      BigButton(icon: Icons.replay_rounded, text: t('أكمل الرسم وأصوّر من جديد', 'Keep drawing, retake later'), filled: false, onTap: _working ? null : () => Navigator.pop(context, true)),
    ],
  );
}

class RewardView extends StatelessWidget {
  const RewardView(this.r, {super.key, this.picture});
  final Reward r;
  final Uint8List? picture;
  @override
  Widget build(BuildContext context) {
    Widget line(String icon, String text, Color c) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Panel(
        color: c,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.35)),
            ),
          ],
        ),
      ),
    );
    return Column(
      children: [
        const Dima(pose: 'cheer', height: 180),
        Text(
          t('رسمة جديدة وإنجاز جديد!', 'New drawing, new win!'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        TweenAnimationBuilder(
          tween: IntTween(begin: 0, end: r.stars),
          duration: const Duration(milliseconds: 900),
          builder: (_, v, _) => Text(
            '⭐ ${n('+$v')}',
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Color(0xFFB7791F)),
          ),
        ),
        if (picture != null) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.memory(picture!, height: 180, fit: BoxFit.contain),
          ),
        ],
        if (r.daily) line('📅', t('أكملت تحدي اليوم وحصلت على ثلاث نجمات إضافية', 'Daily challenge done: 3 bonus stars'), const Color(0xFFFEF0C3)),
        if (r.newLevel != null) line('👑', t('مستوى جديد: ${r.newLevel}', 'New level: ${r.newLevel}'), const Color(0xFFE9DFFE)),
        for (final b in r.badges) line(b.icon, t('وسام جديد: ${b.ar}', 'New badge: ${b.en}'), const Color(0xFFFDE0EF)),
        for (final d in r.unlocked) line('🔓', t('انفتحت رسمة جديدة: ${d.ar}', 'Unlocked: ${d.en}'), const Color(0xFFD6F8E8)),
        const SizedBox(height: 18),
        BigButton(icon: Icons.home_rounded, text: t('رائع، نرسم غيرها', 'Great, draw another'), onTap: () => Navigator.pop(context, false)),
      ],
    );
  }
}
