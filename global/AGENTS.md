# global/ — единый лёгкий Flutter-воркспейс международных приложений ПДД

Живёт внутри общего GitHub-репозитория `degtyarikup-ui/pdd-rossiya-2026`, но полностью изолирован от `../apps/russia` и `../apps/belarus` (свой `pubspec.yaml`, нет Godot и RuStore).
**Для работы над международными приложениями открывайте именно папку `global/`**, чтобы нейросети не загружали контекст России.

## Структура (главное правило)

- **Общий код (95%) → `packages/`:**
  - `packages/pdd_design/` — дизайн-токены, светлая/тёмная тема (единый стиль с РФ), общие виджеты.
  - `packages/pdd_core/` — `CountryConfig`, модели вопросов, движок экзамена (`MC`, `True/False`, `MultiSelect`).
  - `packages/pdd_exam_ui/` — общие экраны (`PddAppShell`, главная, экзамен/тренировка, темы, дисклеймер).
- **Отдельные приложения для сторов (5%) → `apps/<country>/`:**
  - Только `CountryConfig`, языки, Bundle ID / applicationId, иконка, нативные оболочки и `main.dart`.
  - Правки и багфиксы в `packages/` сразу работают во всех странах `apps/*`.
- **Парсеры официальных баз → `content_pipeline/<country>/`:**
  - Полные дампы (`full_bank*.json`) и медиа не коммитятся и скрыты от всех ИИ (`.aiignore` + `.gitignore` + `.claude/settings.json`).

## Когда куда заходить

- **Общий баг / дизайн сразу для всех стран:** открывать `global/` → править `packages/*`.
- **Одна страна (переводы, тексты, иконка, сборка):** открывать `global/apps/<country>/`.
- **Новая страна:** `python3 tools/new_country.py --help`.
- **Справочник по 100 странам и лицензиям:** `../docs/architecture/international-markets.md`.

## Git и частые безопасные пуши (для всех ИИ и команды)

1. Один раз в новой копии запустить `./tools/setup.sh` (включает хук защиты `tools/git-hooks/pre-commit` и делает `flutter pub get`).
2. Перед началом задачи: `git pull --rebase origin main`.
3. После каждого **небольшого законченного шага** (1 фикс / 1 экран / 1 тест):
   - прогнать проверки ниже;
   - добавить **только свои файлы** (`git add <пути>`);
   - сделать коммит, затем `git pull --rebase origin main && git push`.
4. **Запрещено:** `git push --force`, `git reset --hard`, `git clean -fdx`, `git commit --no-verify`.

## Секреты и безопасность (репозиторий ПУБЛИЧНЫЙ)

Никогда не коммитить ключи, токены, пароли, `.env*`, `secrets/`, keystores, `key.properties`, `google-services.json`, `GoogleService-Info.plist`, `*service*account*.json`, личные Drive/Apple `DEVELOPMENT_TEAM` ID.

## Обязательные проверки перед коммитом (из папки `global/`)

```bash
python3 tools/check_secrets.py --staged
dart run tools/check_boundaries.dart
flutter analyze
(cd packages/pdd_core && flutter test)
(cd packages/pdd_exam_ui && flutter test)
(cd apps/israel && flutter test)
```

## Границы

1. `packages/*` никогда не импортируют `apps/*` и не содержат страновых текстов/ассетов.
2. `apps/<A>` никогда не импортирует `apps/<B>`.
3. В каждом `CountryConfig` обязательны дисклеймер «не госорган» и HTTPS-ссылка на официальный источник.
