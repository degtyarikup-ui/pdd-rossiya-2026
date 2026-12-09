# global/ — международные приложения ПДД

Лёгкий Flutter-воркспейс внутри общего репозитория `degtyarikup-ui/pdd-rossiya-2026`: отдельные приложения в сторах, общий дизайн и движок в `packages/`.

## Быстрый старт (1 раз после клонирования)

```bash
./tools/setup.sh
```

Скрипт включит защиту от утечки ключей/паролей (`tools/git-hooks/pre-commit`) и подтянет зависимости (`flutter pub get`).

## Как работать

- **Общий баг / дизайн для всех стран:** открывайте папку `global/` → правки в `packages/*`.
- **Одна страна:** открывайте `global/apps/<country>/` (сейчас готов каркас `apps/israel`).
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
