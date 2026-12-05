# ZakaKey — نظام أكواد التحقق (مجاني 100% على GitHub)

نظام تفعيل كامل لتطبيقاتك المعدّلة، **بدون سيرفر وبدون أي خدمة مدفوعة**.

| الجزء | الوظيفة | التكلفة |
|---|---|---|
| **لوحة التحكم** (`docs/`) | توليد / تعطيل / تجديد / حذف الأكواد | GitHub Pages — مجاني |
| **قاعدة البيانات** (`docs/data/keys.json`) | تحفظ بصمات مشفّرة فقط | المستودع — مجاني |
| **`ZakaKey.dylib`** | يتحقق من الكود داخل التطبيق | GitHub Actions — مجاني |

---

## ✅ الوضع الحالي (جاهز وشغّال)

| الشي | الرابط |
|---|---|
| **لوحة التحكم** | https://1498fhge-prog.github.io/zakakey/ |
| **المستودع** | https://github.com/1498fhge-prog/zakakey |
| **آخر بناء للـ dylib** | https://github.com/1498fhge-prog/zakakey/releases/latest |

كل شي منصّب ومربوط. كل اللي تحتاجه: افتح اللوحة → اكتب الرمز (Token) → ولّد كود.
اسم المستودع معبّى مسبقاً في اللوحة، فما تحتاج تكتبه.

> البناء صار يشتغل على سيرفر لينكس مجاني، يعني ما ينتظر طابور ماك ولا يحتاج دقائق macOS.

---

## كيف يشتغل

```
أنت ──► لوحة التحكم ──► keys.json (بصمات فقط)
                              ▲
                              │
                dylib يقرأ الملف من GitHub
                              │
                    يحسب SHA-256 للكود اللي كتبه المستخدم
                              │
                يطابق البصمة؟  ✅ يفتح   ❌ يقفل
```

**الملف ما يحتوي ولا كود أصلي** — فقط `SHA256(الكود + salt)`.
حتى لو أحد حمّل الملف، ما يقدر يستخرج كود شغّال، ولا يقدر يزوّر واحد
(لأنه لازم يعكس دالة التشفير).

---

## التركيب (منطّب من قبل — للمرجع بس)

> بما أن كل شي جاهز، اقفز مباشرة للخطوة ٣ (الرمز) ثم ٤ (توليد الكود).

### ١) أنشئ المستودع

سوّ مستودع جديد على GitHub — خلّه **Public** — وارفع كل محتويات هذا المجلد
مع الحفاظ على نفس ترتيب المجلدات (مجلد `.github` مهم جداً).

```bash
git init
git add .
git commit -m "ZakaKey init"
git branch -M main
git remote add origin https://github.com/<اسمك>/ZakaKey.git
git push -u origin main
```

### ٢) شغّل GitHub Pages

**Settings → Pages → Source: `GitHub Actions`** — ✅ مسوّاة، واللوحة شغّالة على:

```
https://1498fhge-prog.github.io/zakakey/
```

### ٣) أنشئ رمز دخول (Token)

1. افتح <https://github.com/settings/tokens/new?scopes=repo&description=ZakaKey%20Panel>
2. اختر صلاحية **`repo`** (أو Fine-grained → *Contents: Read and write*)
3. انسخ الرمز، افتح اللوحة، اكتب `اسمك/ZakaKey` + الرمز

> الرمز يبقى في متصفحك فقط، ما يطلع لأي مكان ثاني.

### ٤) ولّد أول كود

املأ النموذج واضغط **توليد**، وبعدها انسخ الأكواد.

⚠️ **هذي المرة الوحيدة اللي راح تشوف فيها الأكواد.**
الملف يحفظ بصمة مشفّرة فقط — لو ضاع الكود، ما ينسترجع، لازم تولّد واحد جديد.

---

## بناء الـ dylib

أي تعديل داخل مجلد `dylib/` (أو تشغيل الـ workflow يدوياً):

**Actions → Build dylib → Run workflow**

البناء يحقن رابط `keys.json` الخاص بمستودعك تلقائياً (يشتغل على سيرفر لينكس مجاني + iOS SDK، بدون ماك)، وبعدين:

- يرفع `ZakaKey.dylib` كـ artifact
- ينشئ Release باسم `build-<رقم>` فيه الملف

نزّله من صفحة **Releases**.

### بناء محلي

على ماك (Xcode):

```bash
cd dylib
ZAKAKEY_URL="https://raw.githubusercontent.com/1498fhge-prog/zakakey/main/docs/data/keys.json" \
  ./build.sh
```

على لينكس (clang + iOS SDK + lld):

```bash
cd dylib
IOS_SDK=/path/to/iPhoneOS16.5.sdk \
ZAKAKEY_URL="https://raw.githubusercontent.com/1498fhge-prog/zakakey/main/docs/data/keys.json" \
  ./build.sh
```

---

## تركيب الـ dylib داخل التطبيق

1. فك ضغط الـ IPA → `Payload/YourApp.app/`
2. سوِّ مجلد `Frameworks/` داخل `.app` (إذا مو موجود) وانسخ `ZakaKey.dylib` فيه
3. أضف أمر التحميل للملف التنفيذي:

```bash
insert_dylib --inplace --weak @executable_path/Frameworks/ZakaKey.dylib \
  Payload/YourApp.app/YourApp
```

أو بـ `optool`:

```bash
optool install -c load -p @executable_path/Frameworks/ZakaKey.dylib \
  -t Payload/YourApp.app/YourApp
```

4. أعد التوقيع:

```bash
ldid -S Payload/YourApp.app/YourApp
ldid -S Payload/YourApp.app/Frameworks/ZakaKey.dylib
```

أو بس وقّع الـ IPA كامل بـ ESign / Sideloadly / TrollStore.

5. أعد ضغط `Payload/` إلى ملف `.ipa` جديد.

---

## اللي يشوفه المستخدم

أول تشغيل، يطلع فوق التطبيق شاشة قفل:

- حقل لإدخال الكود `ZAKA-XXXX-XXXX-XXXX`
- زر **تفعيل**
- معرّف الجهاز + زر **نسخ** (يرسله لك لو الكود مربوط بجهاز)

لو الكود صحيح، الشاشة تختفي والتطبيق يشتغل عادي.
النتيجة تنحفظ محلياً **٧٢ ساعة** (يشتغل بدون إنترنت)، وبعدها يعيد التحقق بهدوء.

رسائل الخطأ جاهزة بالعربي والإنجليزي:
*كود غير صحيح · معطّل · منتهي · مربوط بجهاز آخر · لا يوجد اتصال*.

---

## مميزات اللوحة

- 🔢 توليد دفعة واحدة (إلى ٥٠ كود)
- ⏳ المدة: يوم / ٣ أيام / ١٠ أيام / ٣٠ / ٩٠ / ١٨٠ / ٣٦٥ يوم أو مدى الحياة
- 📱 ربط الكود بجهاز واحد (UDID)
- 📝 ملاحظة (اسم العميل)
- 🔁 تجديد بنفس مدة الكود الأصلية · تفعيل/تعطيل · حذف نهائي
- 🔎 بحث وفلاتر
- 🌐 عربي / إنجليزي (RTL افتراضي)
- 📊 إحصائيات مباشرة

كل عملية تكون commit في المستودع — يعني عندك سجل كامل لكل شي مجاناً.

---

## ملاحظات أمنية

| النقطة | التفصيل |
|---|---|
| الأكواد الأصلية | ما تُحفظ أبداً. فقط `SHA256(الكود + salt)`. |
| الـ salt | موجود في `keys.json`. **لا تغيّره** بعد ما تصدر أكواد، وإلا كل الأكواد القديمة تموت. |
| الرمز (Token) | يبقى في متصفحك فقط. لو تبي أمان أكثر، سوِّ Fine-grained token على هذا المستودع بس. |
| المستودع | يقدر يكون Public — الملف آمن. |
| الكاش | GitHub يخزّن الملف مؤقتاً، فتعطيل كود ياخذ من دقيقة إلى ٥ دقائق لين يتوقف. |
| التجاوز | مثل أي نظام تحقق داخل التطبيق، مبرمج محترف يقدر يعدّل الـ dylib. هذا حال كل الأنظمة؛ هذا يوقف ٩٩٪ من المشاركة العشوائية. |

---

## حل المشاكل

**«الكود غير صحيح» وهو صحيح**
الكود يُنظَّف تلقائياً (حروف كبيرة + إزالة الشرطات والمسافات) قبل الحساب، فالمشكلة مو بالتنسيق.
تأكد أن الـ salt في `keys.json` ما تغيّر، وأنك تعدّل نفس المستودع والفرع اللي يشير له الـ dylib.

**«فشل الدخول» في اللوحة**
الرمز لازم يكون عنده صلاحية `repo` (أو Fine-grained *Contents: Read & write*) على هذا المستودع تحديداً.

**البناء فشل على Actions**
تأكد إن الـ workflow عنده `permissions: contents: write` (موجود افتراضياً بالمشروع).

**شاشة القفل ما تطلع**
تأكد أن الـ dylib محمّل فعلاً:
```bash
otool -L Payload/YourApp.app/YourApp | grep ZakaKey
```

---

## خريطة الملفات

```
.
├── docs/                     ← جذر GitHub Pages
│   ├── index.html            واجهة اللوحة
│   ├── app.js                منطق اللوحة (GitHub API)
│   ├── style.css
│   └── data/keys.json        ← قاعدة البيانات
├── dylib/
│   ├── ZakaKey.h / .m        منطق التحقق + الكاش
│   ├── ZakaKeyUI.m           شاشة التفعيل
│   ├── build.sh              البناء بـ clang
│   └── Makefile              البناء بـ theos
├── tools/genkey.html         مولّد أكواد بدون إنترنت (اختياري)
└── .github/workflows/
    ├── build.yml             يبني الـ dylib → Releases
    └── pages.yml             ينشر اللوحة
```
