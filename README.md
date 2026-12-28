<div dir="rtl">

# ديمة ترسم | DIMA Draw

**خيالك على الورق.** تطبيق Flutter يعلّم الأطفال من ٤ إلى ١٢ سنة الرسم على ورق حقيقي: تظهر الرسمة شبه شفافة فوق بث الكاميرا، ويتتبعها الطفل بقلمه.

حقوق التطوير: البروفيسور عماد محمد فرحان.

## ما يحتويه

- **محرك التتبع:** بث مباشر، شفافية ٠–١٠٠٪، لون وسماكة، تحريك وتكبير وتدوير بإصبعين، عكس، قفل، إخفاء سريع، ملء الشاشة، مصباح وتركيز وإضاءة عند دعم الجهاز.
- **اكتشاف الورقة:** تحديد الزوايا الأربع آليًا أو يدويًا، ووضع الرسمة في منظور الورقة، وتتبع مباشر اختياري.
- **٦٠٨ رسمات SVG أصلية** في ٢٢ قسمًا وأربعة مستويات، كل واحدة مقسمة إلى خطوات تعليمية.
- **تعليم خطوة بخطوة** بصوت عراقي أو فصيح مسجل داخل التطبيق.
- **تحويل الصور إلى خطوط** على الجهاز، و**تلوين رقمي على الشاشة لكل رسومات المكتبة** يُحفظ تلقائيًا ويُستأنف، مع تعبئة وتراجع ودعم ضغط القلم.
- نجوم وأوسمة ومستويات وتحدٍّ يومي وألبوم وشهادة، وقسم لوليّ الأمر خلف بوابة حسابية.
- بلا إعلانات ولا حسابات ولا تتبع. نسخة أندرويد لا تطلب إذن الإنترنت أصلًا.

## التشغيل

</div>

```bash
flutter --version        # 3.50.4 or newer
flutter pub get
flutter run              # on a connected phone or tablet
```

<div dir="rtl">

## الاختبارات

</div>

```bash
flutter analyze
flutter test
```

<div dir="rtl">

تغطي الاختبارات: دقة اكتشاف الورقة (مع يد تغطي الحافة وضوضاء وميلان)، وثبات التتبع، وثبات الرسمة عند القفل، والشفافية، وتحويل الصور، والتعبئة، والحفظ والاستعادة، وسلامة كل رسمة وصوت، وملاءمة كل شاشة لخمسة أحجام بالعربية والإنجليزية.

## بناء أندرويد

</div>

```bash
flutter build apk --release --split-per-abi   # build/app/outputs/flutter-apk/
flutter build appbundle --release             # build/app/outputs/bundle/release/app-release.aab
```

<div dir="rtl">

دون ملف مفاتيح تُوقَّع النسخة توقيعًا تجريبيًا يصلح للتثبيت المباشر ولا يقبله المتجر. للنشر أنشئ مفتاحًا مرة واحدة واحتفظ بنسخة منه:

</div>

```bash
keytool -genkey -v -keystore android/dima.jks -keyalg RSA -keysize 2048 -validity 10000 -alias dima
```

<div dir="rtl">

ثم أنشئ `android/key.properties` (مستبعد من Git):

</div>

```properties
storeFile=dima.jks
storePassword=...
keyAlias=dima
keyPassword=...
```

<div dir="rtl">

## بناء iOS

يتطلب جهاز Mac مع Xcode وحساب Apple Developer:

1. `flutter pub get` ثم `open ios/Runner.xcworkspace`.
2. في **Signing & Capabilities** اختر فريقك. المعرّف: `com.drimad.deemadraw`.
3. `flutter build ipa --release` ثم ارفع الناتج من `build/ios/ipa/` بتطبيق Transporter.

للتحقق من البناء دون توقيع: شغّل **Actions ← Build ← Run workflow** في GitHub.

## نسخة الويب (آيباد وآيفون دون تثبيت)

الرابط: https://dima.murshiduk.com/ وتُحدَّث بالأمر `sh tool/publish_web.sh`.

صفحة تحميل أندرويد للأصدقاء: https://dima.murshiduk.com/apk/

للنشر الموقَّع بالمفتاح الدائم: أضف السر `KEYSTORE_PASSWORD` (20 حرفًا فأكثر) في إعدادات المستودع، ثم شغّل **Actions ← Signed release ← Run workflow**.

تعمل عليها كل الوظائف عدا التتبع المستمر للورقة أثناء حركة الجهاز: يُكتشف موضع الورقة بضغطة زر.

## بنية المشروع

</div>

```
lib/core       theme, strings (ar/en), on-device storage, sound, export
lib/engine     camera, paper detection and tracking, homography, SVG parsing,
               photo-to-lines, flood fill   (no UI, fully unit-tested)
lib/screens    one file per area of the app
lib/widgets    shared controls, Dima, confetti, parent gate, session timer
tool/art       the drawing generator: every picture, the mascot and the icons
tool/voice     the script of all recorded lines
```

<div dir="rtl">

لإضافة رسمة: أضفها في `tool/art/` ثم شغّل `python3 tool/art/build.py`، ويُحدَّث الفهرس آليًا.

## قرارات تقنية

- **الرؤية الحاسوبية مكتوبة بلغة Dart** بدل OpenCV: الوظائف المطلوبة محدودة، والنتيجة تطبيق أصغر بلا مكتبات أصلية إضافية وسلوك متطابق على النظامين.
- **التتبع يعتمد على حواف الورقة** دون ARKit وARCore، فيعمل على كل الأجهزة. إذا خرجت الورقة من الصورة تبقى الرسمة على آخر موضع معروف.
- **الحركات مرسومة بالشيفرة** دون Lottie أو Rive.
- **التخزين** بمكتبة Hive محليًا.

## التراخيص

خط Tajawal برخصة SIL OFL 1.1 (`assets/fonts/OFL.txt`). الرسومات والشخصيات أصلية ومولّدة من `tool/art`. أصوات الإرشاد مولّدة بخدمة ElevenLabs.

</div>
