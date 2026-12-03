# ACITS — Mockoon mock server

Моковый бэкенд для приложения **acits_flutter**. Повторяет формы ответов боевого
`app.acits.ru` (Django REST + SimpleJWT) с красивым связным датасетом и **двумя
организациями**, между которыми можно переключаться прямо в приложении.

| Приют | id | Город | Животные |
|---|---|---|---|
| «Добрые лапы» | 1 | Москва | 8 (Рекс, Мурка, Барон, Ласка, Джек, Соня, Тайсон, Симба) |
| «Верный друг» | 2 | Санкт-Петербург | 6 (Граф, Багира, Локи, Ася, Тор, Феня) |

У каждого приюта свои кураторы, заявители, усыновители, назначения, заметки,
аптека и статистика. Пользователь **Мария Администратова** — админ обоих.

## Запуск

**Через приложение Mockoon (GUI):**
1. Открыть Mockoon → `File → Open environment` → выбрать `mockoon/mockoon.json`.
2. Нажать ▶️ Start. Сервер поднимется на `http://localhost:3000`.

**Через CLI:**
```bash
npx @mockoon/cli start --data mockoon/mockoon.json --port 3000
```

## Как направить приложение на мок

Dev-сборка принимает адрес API через `--dart-define`, код править не нужно:

```bash
# Android-эмулятор (10.0.2.2 — это localhost хост-машины)
fvm flutter run -t test/dev/main.dart --flavor dev --dart-define=ACITS_API_URL=http://10.0.2.2:3000

# iOS-симулятор, web, desktop
fvm flutter run -t test/dev/main.dart --flavor dev --dart-define=ACITS_API_URL=http://localhost:3000
```

То же значение можно ввести на устройстве: debug-экран → Endpoint → Custom (mockoon).
Сохранённый там адрес имеет приоритет над `--dart-define`.

Адрес по умолчанию задаёт `test/dev/env/env_register.dart` (контур dev-0), список контуров —
`AcitsEnvUrls` в `modules/app_services/lib/src/domain/env.dart`.

## Сценарии Patrol против мока

```bash
tool/ci/e2e_mock.sh                                              # все сценарии
tool/ci/e2e_mock.sh --target integration_test/auth_login_test.dart
```

Скрипт поднимает мок из `mockoon/mockoon.json`, направляет на него dev-сборку и гоняет
сценарии из `integration_test/` на запущенном Android-эмуляторе, после прогона мок
останавливает. Нужны Node.js (npx) и `patrol_cli`. Тот же скрипт раз в неделю запускает
workflow **E2E** (`.github/workflows/e2e.yml`).

На симуляторе iOS мок доступен как `localhost`:

```bash
MOCK_HOST=localhost tool/ci/e2e_mock.sh -d <id симулятора>      # id — из `xcrun simctl list devices`
```

Одиннадцать сценариев: вход, повторный вход, вкладки «Сегодня» и «Животные», карточка
животного, добавление назначения (выбор даты, времени, препарата и дозировки), правка
комментария, редактирование загруженного фото, просмотр PDF-карточки, экран регистрации,
смоук локализации.

Сценарии рассчитаны на телефонный эмулятор: на планшете нижнюю панель сменяет боковая.
Отдельное разрешение на HTTP не требуется — dev-сборка ходит на `10.0.2.2` и на `localhost`
как есть. Два прогона одновременно на одной машине запускать нельзя: Patrol занимает
фиксированные порты, второй прогон не находит ни одного сценария (скрипт в этом случае
завершается ошибкой). Сценарию с фото нужен интернет: картинки мок-набора лежат на внешнем
хостинге.

## Переключение между организациями

Приложение шлёт заголовок `x-current-shelter: <id>` на все запросы данных.
Мок отдаёт **разные данные** в зависимости от него (правило по заголовку в
каждом маршруте):

- `x-current-shelter: 1` → «Добрые лапы» (Москва);
- `x-current-shelter: 2` → «Верный друг» (СПб);
- без заголовка → приют 1 (default-fallback, чтобы ничего не падало).

В самом приложении переключение штатное: экран выбора приюта дёргает
`GET /api/v1/users/me/shelters/current/` с нужным `x-current-shelter`, после чего
весь UI (животные, назначения, кураторы, статистика) показывает данные выбранной
организации. Список организаций пользователя отдаёт `GET /api/v1/users/me/shelters/`.

> Быстрая проверка из терминала:
> ```bash
> curl -s -H "x-current-shelter: 2" localhost:3000/api/v1/animals/ | jq '.results[].name'
> ```

## Что внутри (80 маршрутов)

| Группа | Эндпоинты |
|---|---|
| Auth | `POST /api/token/`, `POST /api/token/refresh/` |
| Профиль | `GET/PATCH /api/v1/users/me/`, `.../change_password/` |
| Сброс пароля / верификация | `users/reset-password/`, `.../complete/`, `.../confirm/:uidb64/:token/`, `users/verify-email/…`, `users/verify-worker/…` |
| Приюты | `me/shelters/`, `me/shelters/current/`, `available-shelters/`, `shelters/`, `shelters/:id/` |
| Животные | `animals/`, `animals/:id/`, `species/`, `attributes/`, `stats/`, `:id/files/`, `:id/history/`, `:id/history/pdf/` (одностраничный PDF), `:id/restore/` |
| Усыновления / Передержки / Выпуски | `animals/:id/adoptions/`, `.../overstays/`, `.../releases/` (+ `:id/`) |
| Заметки | `animals/notes/`, `animals/notes/:id/` |
| Кураторы / Заявители / Усыновители / Передержчики | `curators/`, `applicants/`, `adopters/`, `animal_sitters/` (+ `:id/`) |
| Назначения | `prescriptions/`, `prescriptions/:id/`, `prescriptions/executions/` |
| Приют | `shelter/drugs/`, `shelter/workers/` (+ approve/decline) |
| Справочники | `values-for-selection/`, `feedback/` |

Покрытие сверено с живой схемой `dev-01.app.acits.ru/api/schema/` — все 58 путей контракта
представлены (вложенные под-ресурсы животного, передержчики и flow сброса пароля/верификации
добавлены к базовому набору).

- **GET-списки** — пагинация DRF: `{count, next, previous, results[]}`.
- **Детали по `:id`** — правило `x-current-shelter` AND `id` возвращает нужный
  объект нужной организации, с fallback на первый объект приюта 1.
- **Shelter-зависимые** маршруты (животные, кураторы, заявители, усыновители,
  назначения, заметки, аптека, работники, статистика, `shelters/:id`,
  `me/shelters/current`) — по варианту ответа на каждый приют.
- **Глобальные** (одинаковые для всех): `species`, `attributes`,
  `values-for-selection`, `me`, `me/shelters`, `available-shelters`, auth.
- **Мутации** (POST/PATCH/PUT/DELETE) — заглушки: `201`/`200`/`204` с эхом объекта.

## Проверка ошибок

У **каждого** маршрута кроме happy-path добавлены error-варианты ответа с точными
формами боевого бэкенда (сняты с dev/prod). По умолчанию активен успешный ответ;
чтобы проверить обработку ошибки — открой маршрут в Mockoon и **кликни по нужному
error-варианту** (он станет активным, зелёная точка). Ответ отдаётся сразу, без
перезапуска.

Варианты помечены по статусу и причине, например: `401 · неверные креды`,
`401 · битый токен`, `403 · нет x-current-shelter`, `404 · не найдено`,
`400 · валидация`, `429 · throttled`, `500 · server error`. Для гостевых ссылок из
письма (verify-email/verify-worker/reset-password) — `400 · invalid_link`,
`400 · bad_user`, `400 · bad_shelter` (статусы из `frontend_info_status`).

Точные тела (как у Django REST + SimpleJWT):

| Статус | Когда | Тело |
|---|---|---|
| 401 | неверный логин/пароль на `/api/token/` | `{"detail":"No active account found with the given credentials"}` |
| 401 | нет токена | `{"detail":"Authentication credentials were not provided."}` |
| 401 | битый/просроченный токен | `{"detail":"Given token not valid...","code":"token_not_valid","messages":[...]}` |
| 400 | не заполнены поля логина | `{"username":["This field is required."],"password":[...]}` |
| 400 | невалидный POST животного | `{"spec_id":["This field is required."], ...}` |
| 403 | нет заголовка `x-current-shelter` | `{"detail":"Missing or bad current-shelter."}` |
| 403 | доступ к чужому приюту | `{"detail":"User ... does not exist in shelter with id N."}` |
| 404 | ресурс не найден | `{"detail":"Not found."}` |
| 429 | троттлинг | `{"detail":"Request was throttled..."}` |
| 500 | ошибка сервера | `{"detail":"Внутренняя ошибка сервера."}` |

Набор ошибок зависит от типа маршрута: auth-логин → 401/400/429/500; detail-GET →
404/401/403/500; создание → 400/401/403/500; verify/reset-flow → 400 invalid_link/bad_user/
bad_shelter + 500; и т.д. Всего ~320 error-вариантов на 80 маршрутах.

> После проверки не забудь вернуть активным успешный ответ (обычно первый в списке).

## Данные-«якоря»

- Пользователь: **Мария Администратова** (`admin@acits.ru`), `ADMIN` в обоих приютах.
- **Приют 1 «Добрые лапы»** (Москва): животные `1001..1008`, кураторы `101..103`,
  заявители `201/202`, назначения `601..607`, передержчики `701/702`, усыновления `801/802`,
  передержки `811`, выпуски `821`. Мурка `1002` ↔ заявитель Ольга `201`;
  Ласка `1004` ↔ усыновление `801`; Джек `1005` ↔ выпуск `821`.
- **Приют 2 «Верный друг»** (СПб): животные `2001..2006`, кураторы `111/112`,
  заявитель `211`, назначения `611..614`, передержчики `711/712`, усыновления `831`,
  передержки `841`, выпуски `851`. Багира `2002` ↔ заявитель Екатерина `211`.
- Диапазоны id не пересекаются между приютами.
- Связи проброшены в деталку животного: поля `adoption`/`overstay`/`release` у
  соответствующих животных (ATTACHED → adoption, OVEREXPOSURE → overstay,
  PREPARING_TO_RELEASE → release) содержат ссылку на вложенную запись, например
  `/api/v1/animals/1004/adoptions/801/` — так их описывает схема API (`format: uri`).
  Сама запись отдаётся вложенным маршрутом.

## Картинки

- Собаки — `placedog.net` (стабильные фото по `id` 1..255).
- Кошки — `cataas.com` (стабильные по query-seed).

Требуется интернет при отрисовке. Чтобы работать офлайн — замени URL в
`image.large/medium/small` на локальные файлы и переключи response на `FILE`.

## Регенерация

Конфиг собран из живых ответов прода и лежащих рядом скриптов:

```bash
cd mockoon && python3 build.py
```

- `gen_mockoon.py` — датасет и тела ответов (правь данные тут).
- `build_env.py` — сборка Mockoon environment (маршруты, правила, CORS).
- `build.py` — запускает оба по очереди.

Скрипты самодостаточны (справочники `values-for-selection` вшиты). Можно также
редактировать тела прямо в Mockoon GUI — тогда правки вноси и в скрипты, иначе
следующая регенерация их перезатрёт.

> `_bodies.json` — промежуточный артефакт сборки, в VCS не нужен.
