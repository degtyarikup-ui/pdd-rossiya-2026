# global/ — международные приложения ПДД

Лёгкий Flutter-воркспейс внутри общего репозитория `degtyarikup-ui/pdd-rossiya-2026`: отдельные приложения в сторах, общий дизайн и движок в `packages/`.

Израиль с версии 0.3 использует [перенесённый основной клиент](apps/israel/README.md) без игр. Его экраны и сервисы живут в apps/israel/lib.

## Быстрый старт (1 раз после клонирования)

```bash
./tools/setup.sh
python3 content_pipeline/israel/import_datagov.py --download
python3 content_pipeline/israel/verify_bank.py
```

Скрипт включит защиту от утечки ключей/паролей (`tools/git-hooks/pre-commit`) и подтянет зависимости (`flutter pub get`).

Полная база и иллюстрации не хранятся в Git. Перед сборкой Израиля нужен [импорт данных](content_pipeline/israel/README.md).

## Как работать

- **Общий баг / дизайн для всех стран:** открывайте папку `global/` → правки в `packages/*`.
- **Одна страна:** открывайте `global/apps/<country>/` (для Израиля `apps/israel`).
- **Новая страна:** `python3 tools/new_country.py --help`.
- **Правила для любых нейросетей** (ChatGPT/Codex, Claude Code, Gemini/Antigravity, Cursor, Windsurf, Copilot): [AGENTS.md](AGENTS.md).
- **Архитектура:** [docs/architecture.md](docs/architecture.md).

## Проверки

```bash
python3 tools/check_secrets.py --prefix global/
dart run tools/check_boundaries.dart
flutter analyze
(cd packages/pdd_core && flutter test)
(cd packages/pdd_exam_ui && flutter test)
(cd apps/israel && flutter test)
```
