[English](../../CONTRIBUTING.md) · [中文](../zh/CONTRIBUTING.md) · [हिन्दी](../hi/CONTRIBUTING.md) · [Español](../es/CONTRIBUTING.md) · [Français](../fr/CONTRIBUTING.md) · **العربية** · [Русский](../ru/CONTRIBUTING.md)

# المساهمة في acits_flutter

شكرًا لاهتمامك بالمساهمة في **acits_flutter** — عميل موبايل بتقنية Flutter لموقع [acits.ru](https://acits.ru)، برنامج مجاني ومفتوح المصدر لتتبع الحيوانات داخل ملجأ الحيوانات.

هذا المشروع مرخّص بموجب **رخصة MIT**. بمساهمتك، فإنك توافق على ترخيص مساهماتك بنفس الشروط.

المستودع: [github.com/aiserrock/acits-flutter](https://github.com/aiserrock/acits-flutter)

---

## جدول المحتويات

- [المتطلبات الأساسية](#prerequisites)
- [إعداد المشروع](#project-setup)
- [نموذج التفريع (Branching)](#branching-model)
- [رسائل الالتزام (Commit)](#commit-messages)
- [معايير كتابة الكود](#coding-standards)
- [التوطين (Localisation)](#localisation)
- [الاختبار](#testing)
- [قائمة التحقق قبل فتح طلب السحب](#pre-pr-checklist)
- [فتح طلب سحب (Pull Request)](#opening-a-pull-request)
- [الإبلاغ عن الأخطاء](#reporting-bugs)

---

## المتطلبات الأساسية

سلسلة الأدوات مثبّتة على إصدار محدد عبر **FVM** (Flutter Version Management) من خلال ملف `.fvmrc` الموجود في جذر المستودع.

| الأداة | الإصدار |
| --- | --- |
| Flutter | 3.50.0 |
| Dart | 3.14.0 |
| FVM | أحدث إصدار مستقر |

قم بتثبيت FVM وحزمة SDK المحددة:

```bash
dart pub global activate fvm
fvm install
```

استخدم دائمًا البادئة `fvm` مع أوامر Flutter وDart لضمان استخدام حزمة SDK المحددة:

```bash
fvm flutter <command>
fvm dart <command>
```

يلزم أيضًا توفّر سلسلة أدوات Android و/أو iOS تعمل بشكل صحيح (Android Studio / Xcode) لبناء التطبيق وتشغيله.

---

## إعداد المشروع

1. قم بعمل **Fork** للمستودع على GitHub، ثم **استنسخ (clone)** نسختك:

   ```bash
   git clone git@github.com:<your-username>/acits-flutter.git
   cd acits-flutter
   ```

2. **أضف الـ remote الأساسي (upstream)** لتتمكن من مزامنة نسختك:

   ```bash
   git remote add upstream git@github.com:aiserrock/acits-flutter.git
   ```

   > **الخطوتان 3 و4 بأمر واحد.** ينصّب `tool/bootstrap.sh` نسخة SDK المثبّتة، وينسخ قوالب الإعداد الناقصة، ويجلب التبعيات. يمكن تشغيله مجددًا: ملفات الإعداد الموجودة تبقى كما هي.
   >
   > ```bash
   > tool/bootstrap.sh            # --hooks: pre-commit format check
   > ```

3. **اجلب التبعيات (dependencies):**

   ```bash
   fvm flutter pub get
   ```

4. **انسخ قوالب الإعدادات النموذجية.** ملفات إعدادات Firebase مُستثناة من Git (gitignored)؛ انسخ القوالب ذات اللاحقة `*.example` واملأها ببياناتك الخاصة:

   ```bash
   # Android — لكل نكهة (flavour) ملف مستقل:
   cp android/app/src/dev/google-services.json.example android/app/src/dev/google-services.json
   cp android/app/src/prod/google-services.json.example android/app/src/prod/google-services.json
   # iOS
   cp ios/flavors/dev/GoogleService-Info.plist.example ios/flavors/dev/GoogleService-Info.plist
   cp ios/flavors/prod/GoogleService-Info.plist.example ios/flavors/prod/GoogleService-Info.plist
   ```

   > يتبع ملف `key.properties.example` الموجود تحت `android/keystore/` النمط نفسه إذا احتجت إلى إعداد التوقيع (signing) محليًا.

5. **ولّد الكود.** خطوتان مستقلتان: `build_runner` لحقن التبعيات (injectable) والموارد وJSON، و`melos genapi` على حدة لعميل الـ API (يلزم فقط عند تغيّر `doc/api/openapi.json`؛ العميل المولَّد محفوظ في المستودع):

   ```bash
   fvm dart run build_runner build --delete-conflicting-outputs
   melos genapi
   ```

6. **شغّل التطبيق.** توجد نكهتان (flavours)، ولكل منهما نقطة دخول خاصة بها:

   ```bash
   # نكهة dev
   fvm flutter run -t test/dev/main.dart --flavor dev

   # نكهة prod
   fvm flutter run -t lib/main.dart --flavor prod
   ```

---

## نموذج التفريع (Branching)

نتّبع نموذج تفريع على نمط **git-flow**:

| الفرع | الغرض |
| --- | --- |
| `main` | كود مستقر جاهز للإصدار. قابل للنشر دائمًا. لا تستهدفه مباشرة بطلبات السحب. |
| `develop` | فرع التكامل حيث يتم دمج أعمال الميزات. جميع المساهمات تستهدف `develop`. |
| `feature/*` | ميزات وإصلاحات فردية، متفرّعة من `develop`. |

أنشئ فرعك من `develop`:

```bash
git fetch upstream
git checkout develop
git merge upstream/develop
git checkout -b feature/short-descriptive-name
```

تُفتح طلبات السحب دائمًا **مقابل `develop`**، وليس أبدًا مقابل `main`.

---

## رسائل الالتزام (Commit)

نستخدم [**Conventional Commits**](https://www.conventionalcommits.org/). لكل رسالة التزام الصيغة التالية:

```
<type>(<optional scope>): <description>
```

الأنواع الشائعة:

| النوع | المعنى |
| --- | --- |
| `feat` | ميزة جديدة. |
| `fix` | إصلاح خطأ. |
| `refactor` | تغيير في الكود لا يصلح خطأ ولا يضيف ميزة. |
| `docs` | توثيق فقط. |
| `test` | إضافة اختبارات أو تصحيحها. |
| `chore` | تغييرات في عملية البناء أو الأدوات أو التبعيات. |
| `style` | تغييرات تنسيقية لا تؤثر على الكود. |

أمثلة:

```text
feat(animals): add photo gallery to animal detail screen
fix(auth): handle expired token on cold start
docs: update contributing guide for FVM 3.50
```

---

## معايير كتابة الكود

- **طول السطر هو 120** (وليس الافتراضي في Dart وهو 80). نسّق كل تغيير:

  ```bash
  fvm dart format -l 120 lib test
  ```

- **إدارة الحالة تستخدم `flutter_bloc`** مع النوع المختوم (sealed) المشترك `DataState<T>` من حزمة `util`، ويُعرَض عبر `DataStateBuilder`. تُصدر الـ Cubits حالاتها عبر `safeEmit` (امتداد من `util`) لتجنّب الإصدار بعد الإغلاق. حقول النماذج تستخدم `formz`، والنماذج (models) تستخدم `equatable`. لا يُستخدم `freezed`.

- **الأحداث والحالات هي كلاسات مغلقة (sealed).** حيثما يُستخدم BLoC كامل، عرّف أحداثه وحالاته ككلاسات مغلقة مرفقة بملف الـ bloc. يُفضَّل استخدام Cubit مع `DataState<T>` للشاشات ذات نمط الطلب/الاستجابة المباشر.

- **التنقّل يستخدم `go_router`** مع واجهة `RouterService` لكل ميزة: الميزة لا تستورد go_router ولا مسارات التطبيق أبدًا؛ تنفّذ `shell` عقدها وتحقنه فيها. تحمل المسارات المعرّفات في **المسار (path) والاستعلام (query) وليس في `extra`**: يجب أن يمكن إعادة بناء الشاشة بعد إعادة تحميل الصفحة أو عند فتح رابط ملصوق. لا تستخدم استدعاءات `Navigator` الأمرية ولا المسارات المسمّاة.

- **حقن التبعيات يستخدم `get_it` + `injectable` 3.** يُنفَّذ `initDi()` ضمن مسار بدء التشغيل `AppTask` قبل `runApp`. أعد تشغيل `build_runner` بعد أي تعديل على أي تعليق توضيحي (annotation) من نوع `@injectable`. **لا تسجّل الـ Cubits/BLoCs في حاوية حقن التبعيات (DI)** — بل وفّرها عبر `BlocProvider` في ودجت الشاشة ومرّر تبعياتها عبر الـ constructor. لا يُقرأ `getIt` إلا حيث تُجمَّع الشاشات (builders الموجّه في `modules/shell`)، وليس داخل Cubit أو ودجت أبدًا.

- **الشبكات تستخدم عميل dio واحدًا خلف طبقة منافذ ومحوّلات (ports and adapters)** في `modules/base/core` (جزء `api/`). تعتمد الميزات والمستودعات على واجهات `<Feature>ApiPort` التي تتعامل مع كائنات DTO الخاصة بنا (`modules/base/core/lib/api/ports/dto/`)؛ أما العميل المولَّد بواسطة `swagger_parser` فيوجد فقط في `modules/base/core/lib/api/adapters/` ولا يتسرّب إلى الطبقات الأعلى. تحوّل المستودعات كائنات DTO إلى كيانات النطاق وتعيد `Result<Failure, T>`. لا يوجد Chopper. لا تُعدّل يدويًا الملفات المولَّدة. لكائنات DTO المكتوبة يدويًا استخدم `@JsonSerializable` مع `part '<name>.g.dart';`.

- **التخزين** يمرّ عبر الأغلفة (wrappers) الموجودة في `modules/app_services` (`PreferenceStorage` و`AuthRepository`، وأسماء المفاتيح في `StorageKeys`) حول `flutter_secure_storage` و`shared_preferences`. أسماء المفاتيح هي صيغة البيانات على الأجهزة التي تحمل إصدارات منشورة: اقرأ `doc/storage.md` قبل إعادة تسمية أي مفتاح. لا تستدعِ `SharedPreferences.getInstance()` مباشرة من الميزات.

- **يُفضَّل استخدام استيرادات `package:`** (`package:<module>/...`) بدلًا من الاستيرادات النسبية (relative). تكشف كل وحدة عن ملف barrel واحد هو `<module>.dart`، ولا تستورد الحزم الأخرى سواه؛ ولا يجوز الوصول إلى `src/` الخاص بحزمة أخرى.

- **التعليقات التوثيقية (doc-comments) تُكتب باللغة الروسية** لتتوافق مع قاعدة الكود الحالية.

### هيكل المشروع

```text
acits_flutter/
├── lib/                  # التطبيق الجذر: نقطة الدخول، مسار بدء التشغيل AppTask، تجميع حقن التبعيات
│   └── di/               # حاوية get_it + injectable
├── test/dev/             # نقطة دخول نسخة dev وأدوات التصحيح (خارج lib/)
└── modules/
    ├── base/             # الحزم الأساسية، مجلد لكل حزمة:
    │   ├── util/         # Result/Failure و DataState و AppTask والتسجيل (logging)
    │   ├── network/      # عميل dio والمعترِضات (interceptors)
    │   ├── core/         # domain/ (الكيانات المشتركة وواجهات المستودعات) + api/ (المنافذ، كائنات DTO الخاصة بنا، محوّل swagger_parser)
    │   ├── navigation/   # ثوابت المسارات
    │   ├── localization/ # LocaleKeys المولَّد (لا يُعدَّل)
    │   ├── observability/# تقارير الأخطاء، التحليلات، تنقية البيانات
    │   └── di/           # نسخة getIt
    ├── ui_kit/           # رموز Material 3، نقاط التوقف، AdaptiveScaffold، المكوّنات
    ├── animals/ · …      # حزم الميزات: data / domain / presentation
    ├── app_services/     # الخدمات التي تربط الميزات: الجلسة، التخزين، سجلات حقن التبعيات
    └── shell/            # الشاشات التي تجمع الميزات، شجرة الموجّه (router)
```

---

## التوطين (Localisation)

يستخدم التوطين حزمة **easy_localization**. توجد الترجمات في `assets/translations/en.json` و`assets/translations/ru.json`، وتُولَّد المفاتيح في `LocaleKeys` (`modules/base/localization/lib/src/locale_keys.g.dart`). كل من الإنجليزية والروسية مكتملتان، واللغة الاحتياطية (fallback) هي `ru`.

**لا يُسمح بأي نصوص ظاهرة للمستخدم مكتوبة مباشرة (hardcoded)** في واجهة المستخدم.

لإضافة نص:

1. أضف **نفس المفتاح** إلى **كلٍّ** من `assets/translations/en.json` **و** `assets/translations/ru.json`.
2. أعد توليد المفاتيح:

   ```bash
   fvm dart run melos run l10n
   ```

3. استخدمه في الكود:

   ```dart
   Text(LocaleKeys.someKey.tr())
   ```

---

## الاختبار

- **اختبارات الوحدة (Unit) وBLoC/Cubit** موجودة في `test/unit/` وتستخدم `mocktail` + `bloc_test`:

  ```bash
  fvm flutter test
  ```

  لتشغيل ملف واحد أو المطابقة بالاسم:

  ```bash
  fvm flutter test test/unit/path/to/foo_test.dart
  fvm flutter test --name "description substring"
  ```

- **اختبارات شاملة (End-to-end)** تستخدم **Patrol** (`integration_test/`، مُعدَّة في قسم `patrol:` من `pubspec.yaml`):

  ```bash
  patrol test --flavor dev
  ```

  مقابل خادم mock المحلي ومن دون backend (يشغّل Mockoon، ويوجّه بناء dev إليه، وينفّذ كل السيناريوهات على محاكي Android المشغَّل؛ ويشغّل workflow الأسبوعي **E2E** السكربت نفسه):

  ```bash
  tool/ci/e2e_mock.sh
  ```

  السيناريوهات نفسها على محاكي iOS، حيث يكون خادم mock على `localhost`:

  ```bash
  MOCK_HOST=localhost tool/ci/e2e_mock.sh -d <simulator id>
  ```

يجب أن تُشحَن الميزات الجديدة مع اختبارات. يجب أن تتضمّن إصلاحات الأخطاء اختبار انحدار (regression) عندما يكون ذلك عمليًا.

---

## قائمة التحقق قبل فتح طلب السحب

قبل فتح طلب سحب (pull request)، تأكد من كل بند أدناه:

- [ ] الكود منسَّق: `fvm dart format -l 120 lib test`.
- [ ] التحليل الساكن (static analysis) نظيف: `fvm flutter analyze`.
- [ ] جميع الاختبارات ناجحة: `fvm flutter test`.
- [ ] تمت إعادة توليد الكود المولَّد إذا تغيّر أي تعليق توضيحي من نوع `@injectable` / `@JsonSerializable`: `fvm dart run build_runner build --delete-conflicting-outputs`؛ وإذا تغيّرت مواصفة OpenAPI: `melos genapi`.
- [ ] تمت إضافة مفاتيح التوطين الجديدة إلى **كلا** الملفين `en.json` و`ru.json`، وتمت إعادة توليد `LocaleKeys`.
- [ ] لا توجد نصوص ظاهرة للمستخدم مكتوبة مباشرة (hardcoded) متبقية في واجهة المستخدم.
- [ ] الالتزامات (commits) تتبع معيار Conventional Commits.
- [ ] الفرع مبنيّ على `develop`.

التزم (commit) بأي ملفات معاد توليدها — الملفات المولَّدة الملتزم بها في المستودع هي المصدر الموثوق للمحلِّل (analyser).

---

## فتح طلب سحب (Pull Request)

1. ادفع فرع الميزة الخاص بك إلى نسختك (fork):

   ```bash
   git push -u origin feature/short-descriptive-name
   ```

2. افتح طلب سحب **مقابل `develop`** على المستودع الأساسي (upstream).

3. املأ وصف طلب السحب: ما الذي تغيّر، ولماذا، وكيف تم اختباره. **اربط التذكرة (issue) ذات الصلة** (مثل `Closes #123`) لتُتَابع وتُغلق تلقائيًا عند الدمج.

4. تأكد من أن **CI أخضر (ناجح).** يقوم سير العمل (workflow) في `.github/workflows/ci.yml` بتشغيل التحليل + الاختبار، وبناء APK لنكهة dev على Android، وبناء غير موقَّع (unsigned) على iOS.

5. عالِج ملاحظات المراجعة عبر دفع التزامات (commits) إضافية إلى نفس الفرع.

اجعل طلبات السحب مركّزة وصغيرة بشكل معقول — تُراجَع طلبات السحب الصغيرة وتُدمَج بشكل أسرع.

---

## الإبلاغ عن الأخطاء

يُرجى فتح تذكرة (issue) على GitHub باستخدام **قوالب التذاكر (issue templates)** المتوفرة. يتضمّن تقرير الخطأ الجيد:

- عنوانًا واضحًا وواصفًا.
- خطوات إعادة الإنتاج (reproduce).
- السلوك المتوقَّع مقابل السلوك الفعلي.
- النكهة (`dev` / `prod`)، والجهاز، وإصدار نظام التشغيل.
- السجلات (logs)، أو لقطات الشاشة، أو تسجيل شاشة عند الحاجة.

ابحث في التذاكر الموجودة أولًا لتجنّب التكرار. للتقارير الحساسة أمنيًا، تواصل مع القائمين على المشروع بشكل خاص بدلًا من فتح تذكرة عامة.

---

شكرًا لمساعدتك في تحسين acits_flutter ودعم ملاجئ الحيوانات.
