import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/audio.dart';
import '../core/i18n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../engine/library.dart';
import '../widgets/common.dart';

const avatars = ['👧', '👦', '🧕', '🐱', '🦋', '🦄', '🦁', '🚀'];

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          // Tiles paint their ink on the nearest Material.
          Material(
            type: MaterialType.transparency,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
          ),
        ],
      ),
    ),
  );
}

Widget _switch(String title, String sub, bool v, ValueChanged<bool> f) => SwitchListTile(
  contentPadding: EdgeInsets.zero,
  title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
  subtitle: sub.isEmpty ? null : Text(sub, style: const TextStyle(fontSize: 14)),
  value: v,
  onChanged: f,
);

/// What a child may change freely: language, voice and sounds.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => AppPage(
      title: t('الإعدادات', 'Settings'),
      maxWidth: 640,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Section(t('اللغة', 'Language'), [
            SizedBox(
              width: double.infinity,
              child: SegmentedButton(
                segments: const [
                  ButtonSegment(value: 'ar', label: Text('العربية')),
                  ButtonSegment(value: 'en', label: Text('English')),
                ],
                selected: {store.lang},
                onSelectionChanged: (s) => store.update(() => store.lang = s.first),
              ),
            ),
          ]),
          _Section(t('الصوت', 'Sound'), [
            _switch(t('إرشادات صوتية', 'Voice guidance'), t('جمل عربية مشجعة وشرح للخطوات', 'Spoken in Arabic only'), store.voice, (v) => store.update(() => store.voice = v)),
            if (store.voice && store.isArabic)
              SizedBox(
                width: double.infinity,
                child: SegmentedButton(
                  segments: const [
                    ButtonSegment(value: true, label: Text('لهجة عراقية')),
                    ButtonSegment(value: false, label: Text('عربية فصيحة')),
                  ],
                  selected: {store.iraqi},
                  onSelectionChanged: (s) {
                    store.update(() => store.iraqi = s.first);
                    sound.sayName('hello');
                  },
                ),
              ),
            _switch(t('مؤثرات صوتية', 'Sound effects'), '', store.sounds, (v) => store.update(() => store.sounds = v)),
          ]),
          BigButton(icon: Icons.shield_rounded, text: t('قسم وليّ الأمر', 'Parents'), filled: false, onTap: () => openParents(context)),
          const SizedBox(height: 22),
          Center(child: Image.asset('assets/images/logo.png', width: 76)),
          const SizedBox(height: 8),
          Text(
            t('ديمة ترسم  •  خيالك على الورق', 'DIMA Draw  •  Your imagination on paper'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Text(
            t('حقوق التطوير: البروفيسور عماد محمد فرحان', 'Developed by Professor Imad Mohammed Farhan'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: C.soft),
          ),
        ],
      ),
    ),
  );
}

Future<void> openParents(BuildContext context) async {
  if (await parentGate(context) && context.mounted) Navigator.push(context, go(const ParentScreen()));
}

class ParentScreen extends StatefulWidget {
  const ParentScreen({super.key});
  @override
  State<ParentScreen> createState() => _ParentScreenState();
}

class _ParentScreenState extends State<ParentScreen> {
  late final _name = TextEditingController(text: store.name);
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Widget _stat(String v, String l) => Expanded(
    child: Column(
      children: [
        Text(
          v,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: C.deep),
        ),
        Text(
          l,
          textAlign: TextAlign.center,
          style: const TextStyle(color: C.soft, fontSize: 14),
        ),
      ],
    ),
  );

  Future<void> _delete(String title, String body, Future<void> Function() f) async {
    if (!await confirm(context, title, body, t('حذف نهائي', 'Delete for good'), color: Colors.red.shade600)) return;
    await f();
    if (mounted) toast(context, t('تم الحذف', 'Deleted'));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final cats = store.doneCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      final top = cats.isEmpty ? 1 : cats.first.value;
      return AppPage(
        title: t('قسم وليّ الأمر', 'Parents'),
        maxWidth: 700,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Section(t('تقدّم الطفل', 'Progress'), [
              Row(
                children: [
                  _stat(n(store.total), t('رسمة منجزة', 'finished')),
                  _stat(n(store.stars), t('نجمة', 'stars')),
                  _stat(n((store.secondsDrawn / 60).round()), t('دقيقة رسم', 'minutes')),
                  _stat(n(store.earned.length), t('وسام', 'badges')),
                ],
              ),
              const SizedBox(height: 10),
              Text(t('المستوى الحالي: ${store.levelName()}', 'Level: ${store.levelName()}'), style: const TextStyle(fontWeight: FontWeight.w700)),
              if (cats.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(t('أكثر الأقسام رسمًا', 'Favourite sections'), style: const TextStyle(fontWeight: FontWeight.w700)),
                for (final c in cats.take(6))
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Row(
                      children: [
                        SizedBox(width: 150, child: Text(library.category(c.key).name, maxLines: 1, overflow: TextOverflow.ellipsis)),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(value: c.value / top, minHeight: 12, color: C.purple, backgroundColor: C.line),
                          ),
                        ),
                        SizedBox(
                          width: 36,
                          child: Text(
                            n(c.value),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ]),
            _Section(t('الطفل', 'Child'), [
              TextField(
                controller: _name,
                maxLength: 20,
                onChanged: (v) {
                  if (v.trim().isNotEmpty) store.update(() => store.name = v.trim());
                },
                decoration: InputDecoration(
                  labelText: t('الاسم', 'Name'),
                  counterText: '',
                  filled: true,
                  fillColor: C.cream,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < avatars.length; i++)
                    Press(
                      label: t('صورة رمزية', 'Avatar'),
                      onTap: () => store.update(() => store.avatar = i),
                      child: Container(
                        width: 54,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: C.cream,
                          shape: BoxShape.circle,
                          border: Border.all(color: store.avatar == i ? C.deep : C.line, width: store.avatar == i ? 4 : 2),
                        ),
                        child: Text(avatars[i], style: const TextStyle(fontSize: 26)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton(
                  segments: [
                    ButtonSegment(value: true, label: Text(t('بنت', 'Girl'))),
                    ButtonSegment(value: false, label: Text(t('ولد', 'Boy'))),
                  ],
                  selected: {store.girl},
                  onSelectionChanged: (s) => store.update(() => store.girl = s.first),
                ),
              ),
            ]),
            _Section(t('مدة جلسة الرسم', 'Session length'), [
              Text(
                t('عند انتهاء المدة يقترح التطبيق استراحة، والمتابعة تحتاج موافقتك.', 'When time is up the app suggests a rest; going on needs you.'),
                style: const TextStyle(color: C.soft, height: 1.4),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in const [0, 10, 15, 20, 30, 45, 60])
                    ChoiceChip(
                      label: Text(m == 0 ? t('بلا حد', 'No limit') : minutes(m), style: const TextStyle(fontWeight: FontWeight.w700)),
                      selected: store.sessionMinutes == m,
                      showCheckmark: false,
                      selectedColor: const Color(0xFFE9DFFE),
                      backgroundColor: C.cream,
                      onSelected: (_) => store.update(() => store.sessionMinutes = m),
                    ),
                ],
              ),
            ]),
            _Section(t('خيارات الرسم', 'Drawing options'), [
              _switch(t('فتح جميع الرسومات', 'Unlock every drawing'), t('دون انتظار الإنجازات', 'No need to earn them'), store.unlockAll, (v) => store.update(() => store.unlockAll = v)),
              _switch(
                t('كاميرا عالية الدقة', 'High-resolution camera'),
                t('صورة أوضح للأجهزة القوية، مع استهلاك أكبر للبطارية', 'Sharper on fast devices, uses more battery'),
                store.hdCamera,
                (v) => store.update(() => store.hdCamera = v),
              ),
            ]),
            _Section(t('تصدير وطباعة', 'Export and print'), [
              Text(
                t('افتح أي رسمة في ألبوم الإنجازات لتجد أزرار الحفظ في معرض الصور والمشاركة والطباعة.', 'Open any picture in the album to save it to the gallery, share or print it.'),
                style: const TextStyle(height: 1.5),
              ),
            ]),
            _Section(t('الخصوصية والبيانات', 'Privacy and data'), [
              Text(
                t(
                  'كل شيء محفوظ على هذا الجهاز فقط. لا إعلانات ولا تتبع ولا تسجيل دخول، ولا يرسل التطبيق أي صورة أو معلومة عبر الإنترنت.',
                  'Everything stays on this device. No ads, tracking or sign-in, and nothing is sent over the internet.',
                ),
                style: const TextStyle(height: 1.5),
              ),
              const SizedBox(height: 6),
              Text(
                t(
                  'في الألبوم ${n(store.album.length)} صورة، وفي المكتبة الخاصة ${n(store.custom.length)} رسمة.',
                  '${store.album.length} album pictures and ${store.custom.length} own drawings stored.',
                ),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              BigButton(
                icon: Icons.photo_library_outlined,
                text: t('حذف صور الألبوم', 'Delete album pictures'),
                filled: false,
                color: Colors.red.shade700,
                height: 50,
                onTap: () =>
                    _delete(t('حذف كل الصور؟', 'Delete all pictures?'), t('تبقى النجوم والأوسمة، وتُحذف الصور نهائيًا.', 'Stars and badges stay; pictures are gone for good.'), store.deletePhotos),
              ),
              const SizedBox(height: 8),
              BigButton(
                icon: Icons.delete_forever_rounded,
                text: t('حذف كل البيانات والبدء من جديد', 'Erase everything'),
                color: Colors.red.shade700,
                height: 50,
                onTap: () => _delete(
                  t('حذف كل شيء؟', 'Erase everything?'),
                  t('ستُحذف الصور والنجوم والأوسمة والرسومات الخاصة ولا يمكن استرجاعها.', 'Pictures, stars, badges and own drawings are erased and cannot be recovered.'),
                  store.deleteEverything,
                ),
              ),
            ]),
            if (kDebugMode) const Center(child: Text('debug build')),
          ],
        ),
      );
    },
  );
}
