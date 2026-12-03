[English](../../CONTRIBUTING.md) · [中文](../zh/CONTRIBUTING.md) · [हिन्दी](../hi/CONTRIBUTING.md) · [Español](../es/CONTRIBUTING.md) · [Français](../fr/CONTRIBUTING.md) · [العربية](../ar/CONTRIBUTING.md) · **Русский**

# Участие в разработке acits_flutter

Спасибо за интерес к проекту **acits_flutter** — мобильному клиенту на Flutter для [acits.ru](https://acits.ru), свободному программному обеспечению с открытым исходным кодом для учёта животных в приюте.

Проект распространяется по лицензии **MIT**. Отправляя свой вклад, вы соглашаетесь с тем, что он будет лицензирован на тех же условиях.

Репозиторий: [github.com/aiserrock/acits-flutter](https://github.com/aiserrock/acits-flutter)

---

## Содержание

- [Требования](#требования)
- [Настройка проекта](#настройка-проекта)
- [Модель ветвления](#модель-ветвления)
- [Сообщения коммитов](#сообщения-коммитов)
- [Стандарты кода](#стандарты-кода)
- [Локализация](#локализация)
- [Тестирование](#тестирование)
- [Чек-лист перед PR](#чек-лист-перед-pr)
- [Создание pull request](#создание-pull-request)
- [Сообщения об ошибках](#сообщения-об-ошибках)

---

## Требования

Инструментарий зафиксирован через **FVM** (Flutter Version Management) в файле `.fvmrc` в корне репозитория.

| Инструмент | Версия |
| --- | --- |
| Flutter | 3.50.0 |
| Dart | 3.14.0 |
| FVM | актуальная стабильная |

Установите FVM и зафиксированный SDK:

```bash
dart pub global activate fvm
fvm install
```

Всегда добавляйте префикс `fvm` к командам Flutter и Dart, чтобы использовался зафиксированный SDK:

```bash
fvm flutter <команда>
fvm dart <команда>
```

---

## Настройка проекта

1. **Сделайте форк** репозитория на GitHub и **клонируйте** свой форк:

   ```bash
   git clone git@github.com:<ваш-логин>/acits-flutter.git
   cd acits-flutter
   ```

2. **Добавьте upstream-remote**, чтобы держать форк в актуальном состоянии:

   ```bash
   git remote add upstream git@github.com:aiserrock/acits-flutter.git
   ```

3. **Установите зависимости:**

   ```bash
   fvm flutter pub get
   ```

4. **Скопируйте шаблоны конфигурации.** Файлы конфигурации Firebase добавлены в gitignore; скопируйте шаблоны `*.example` и заполните их своими данными:

   ```bash
   # Android — по одному файлу на каждый флейвор:
   cp android/app/src/dev/google-services.json.example android/app/src/dev/google-services.json
   cp android/app/src/prod/google-services.json.example android/app/src/prod/google-services.json
   # iOS
   cp ios/flavors/dev/GoogleService-Info.plist.example ios/flavors/dev/GoogleService-Info.plist
   cp ios/flavors/prod/GoogleService-Info.plist.example ios/flavors/prod/GoogleService-Info.plist
   ```

   > Шаблон `key.properties.example` в `android/keystore/` работает так же, если нужно локально настроить подпись.

5. **Сгенерируйте код.** Два независимых прохода: `build_runner` для DI (injectable), ассетов и JSON, и отдельно `melos genapi` для API-клиента (нужен только при изменении `doc/api/openapi.json`, сгенерированный клиент закоммичен):

   ```bash
   fvm dart run build_runner build --delete-conflicting-outputs
   ```

6. **Запустите приложение.** Существуют два флейвора, каждый со своей точкой входа:

   ```bash
   # флейвор dev
   fvm flutter run -t test/dev/main.dart --flavor dev

   # флейвор prod
   fvm flutter run -t lib/main.dart --flavor prod
   ```

7. **По желанию: включите pre-commit хук.** Он запускает ту же проверку формата, что и CI, когда в коммите есть Dart-файлы, и джоба Lint не падает на форматировании:

   ```bash
   git config core.hooksPath .githooks
   ```

---

## Модель ветвления

Мы придерживаемся модели ветвления в стиле **git-flow**:

| Ветка | Назначение |
| --- | --- |
| `main` | Стабильный, готовый к релизу код. |
| `develop` | Интеграционная ветка, куда попадают фичи. |
| `feature/*` | Отдельные фичи и исправления, ответвлённые от `develop`. |

Создавайте ветку от `develop`:

```bash
git checkout develop
git pull upstream develop
git checkout -b feature/short-descriptive-name
```

Pull request всегда открывается **в ветку `develop`**, никогда в `main`.

---

## Сообщения коммитов

Мы используем [**Conventional Commits**](https://www.conventionalcommits.org/). Каждое сообщение коммита имеет вид:

```
<тип>(<необязательная область>): <описание>
```

Основные типы:

| Тип | Значение |
| --- | --- |
| `feat` | Новая функциональность. |
| `fix` | Исправление ошибки. |
| `refactor` | Изменение кода без исправления ошибки и без новой функциональности. |
| `docs` | Только документация. |
| `test` | Добавление или исправление тестов. |
| `chore` | Изменения сборки, инструментария или зависимостей. |
| `style` | Форматирование без влияния на код. |

Примеры:

```text
feat(animal-card): add vaccination history section
fix(login): handle expired refresh token
docs: update contributing guide for FVM 3.50
```

---

## Стандарты кода

- **Длина строки — 120** (не дефолтные 80 в Dart). Форматируйте каждое изменение:

  ```bash
  fvm dart format -l 120 lib test
  ```

- **Управление состоянием — `flutter_bloc`** вместе с общим sealed-типом `DataState<T>` из пакета `util`, отображаемым через `DataStateBuilder`. Cubit'ы эмитят через `safeEmit` (расширение из `util`), чтобы не эмитить после закрытия. Поля форм используют `formz`; модели — `equatable`. `freezed` не используется.

- **События и состояния — sealed-классы.** Там, где используется полноценный BLoC, объявляйте его события и состояния как sealed-классы, прикреплённые к файлу блока. Для простых экранов «запрос/ответ» предпочтителен Cubit с `DataState<T>`.

- **Навигация — `go_router`** с интерфейсами `RouterService` у каждой фичи: фича не импортирует go_router и маршруты приложения, контракт реализует `shell` и передаёт его внутрь. Маршрут несёт идентификаторы в **пути и query, а не в `extra`**: экран должен восстанавливаться после перезагрузки страницы и по вставленной ссылке. Не используйте императивные вызовы `Navigator` и именованные маршруты.

- **Внедрение зависимостей — `get_it` + `injectable` 3.** `initDi()` вызывается в `main` перед `runApp`. Перезапускайте `build_runner` после изменения любой аннотации `@injectable`. **Не регистрируйте Cubit/BLoC в DI** — предоставляйте их через `BlocProvider` на уровне виджета экрана, а зависимости передавайте через конструктор. `getIt` читается только там, где собираются экраны (билдеры роутера в `modules/shell`), и никогда внутри Cubit или виджета.

- **Сеть — один dio-клиент за слоем портов и адаптеров** в `modules/base/core` (половина `api/`). Фичи и репозитории зависят от интерфейсов `<Feature>ApiPort` и наших DTO (`modules/base/core/lib/api/ports/dto/`); сгенерированный `swagger_parser`-клиент живёт только в `modules/base/core/lib/api/adapters/` и выше не поднимается. Репозитории переводят DTO в доменные сущности и возвращают `Result<Failure, T>`. Chopper в проекте нет. Никогда не редактируйте сгенерированные файлы вручную. Для рукописных DTO используйте `@JsonSerializable` с `part '<name>.g.dart';`.

- **Хранилище** используется через обёртки в `modules/app_services` (`PreferenceStorage`, `AuthRepository`, имена ключей в `StorageKeys`) вокруг `flutter_secure_storage` и `shared_preferences`. Имена ключей — формат данных на устройствах с выпущенными сборками: перед переименованием прочитайте `doc/storage.md`. Не вызывайте `SharedPreferences.getInstance()` напрямую из фич.

- **Предпочитайте импорты `package:`** (`package:<модуль>/...`) относительным импортам. У каждого модуля один barrel-файл `<модуль>.dart`, другие пакеты импортируют только его; `src/` чужого пакета не трогаем.

- **Doc-комментарии пишутся на русском**, чтобы соответствовать существующей кодовой базе.

### Структура проекта

```text
acits_flutter/
├── lib/                  # корневое приложение: точка входа, стартовый пайплайн AppTask, сборка DI
│   └── di/               #   контейнер get_it + injectable
├── test/dev/             # точка входа dev-флейвора и отладочные инструменты (вне lib/)
└── modules/
    ├── base/             # базовые пакеты, по папке на каждый:
    │   ├── util/         #   Result/Failure, DataState, AppTask, логирование, порты платформы
    │   ├── network/      #   dio-клиент и интерцепторы
    │   ├── core/         #   domain/ (общие сущности, интерфейсы репозиториев)
    │   │                 #   + api/ (порты и наши DTO, адаптер swagger_parser)
    │   ├── navigation/   #   константы маршрутов
    │   ├── localization/ #   сгенерированный LocaleKeys
    │   ├── observability/#   отчёты об ошибках, аналитика, очистка данных
    │   └── di/           #   экземпляр getIt
    ├── ui_kit/           # токены Material 3, брейкпоинты, AdaptiveScaffold, компоненты
    ├── animals/ · …      # пакеты фич: data / domain / presentation
    ├── app_services/     # сервисы, связывающие фичи: сессия, хранилище, DI-регистры
    └── shell/            # экраны, собирающие фичи, дерево роутера
```

---

## Локализация

Локализация использует **easy_localization**. Переводы находятся в `assets/translations/en.json` и `assets/translations/ru.json`, а ключи генерируются в `LocaleKeys` (`modules/base/localization/lib/src/locale_keys.g.dart`). Английский и русский заполнены полностью; локаль по умолчанию (fallback) — `ru`.

**Хардкод пользовательских строк** в UI недопустим.

Чтобы добавить строку:

1. Добавьте **одинаковый ключ** в **оба** файла: `assets/translations/en.json` **и** `assets/translations/ru.json`.
2. Перегенерируйте ключи:

   ```bash
   fvm dart run melos run l10n
   ```

3. Используйте в коде:

   ```dart
   Text(LocaleKeys.someKey.tr())
   ```

---

## Тестирование

- **Юнит- и BLoC/Cubit-тесты** лежат в `test/unit/` и используют `mocktail` + `bloc_test`:

  ```bash
  fvm flutter test
  ```

  Запуск одного файла или по имени:

  ```bash
  fvm flutter test test/unit/path/to/foo_test.dart
  fvm flutter test --name "description substring"
  ```

- **Ключи виджетов для тестов** — константы рядом с экранами (`AuthTestKeys` в `auth`), общие для виджет-тестов и сценариев Patrol. Не набирайте ту же строку ключа в тесте.

- **End-to-end тесты** используют **Patrol** (`integration_test/`, настройки в блоке `patrol:` файла `pubspec.yaml`):

  ```bash
  patrol test --flavor dev
  ```

Новые фичи следует сопровождать тестами. Исправления ошибок по возможности должны включать регрессионный тест.

---

## Чек-лист перед PR

Перед открытием pull request убедитесь, что выполнен каждый пункт:

- [ ] Код отформатирован: `fvm dart format -l 120 lib test`.
- [ ] Статический анализ чист: `fvm flutter analyze`.
- [ ] Все тесты проходят: `fvm flutter test`.
- [ ] Сгенерированный код перегенерирован, если менялись аннотации `@injectable` / `@JsonSerializable`: `fvm dart run build_runner build --delete-conflicting-outputs`; если менялась спецификация OpenAPI — `melos genapi`.
- [ ] Новые ключи локализации добавлены в **оба** файла `en.json` и `ru.json`, а `LocaleKeys` перегенерирован.
- [ ] В UI не осталось хардкода пользовательских строк.
- [ ] Коммиты соответствуют Conventional Commits.
- [ ] Ветка основана на `develop`.

---

## Создание pull request

1. Отправьте свою feature-ветку в форк:

   ```bash
   git push -u origin feature/short-descriptive-name
   ```

2. Откройте pull request **в ветку `develop`** upstream-репозитория.

3. Заполните описание PR: что изменилось, зачем и как это тестировалось. Свяжите связанные issue.

4. Убедитесь, что **CI зелёный.** Workflow в `.github/workflows/ci.yml` запускает анализ + тесты, сборку Android dev APK и сборку iOS без подписи.

5. Отвечайте на замечания ревью, добавляя новые коммиты в ту же ветку.

---

## Сообщения об ошибках

Пожалуйста, создавайте issue на GitHub, используя предоставленные **шаблоны issue**. Хороший отчёт об ошибке содержит:

- Понятный, описательный заголовок.
- Шаги для воспроизведения.
- Ожидаемое и фактическое поведение.
- Флейвор (`dev` / `prod`), устройство и версию ОС.
- Логи, скриншоты или запись экрана, если уместно.

Сначала поищите среди существующих issue, чтобы избежать дублей.

---

Спасибо, что помогаете улучшать acits_flutter и поддерживаете приюты для животных.
