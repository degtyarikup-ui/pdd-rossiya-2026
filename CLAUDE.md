# PDD workspace

Приложения самостоятельны: Россия — `apps/russia`, новая Беларусь — `apps/belarus`,
международные страны — отдельный лёгкий workspace `global/` (`global/AGENTS.md`).
Общие UI-токены РФ/РБ — `packages/pdd_ui`; проверки изоляции — `tools/multi_app`.
Сначала читать AGENTS.md выбранного приложения. Старые BY/RS не трогать.
План РФ/РБ — `docs/architecture/multi-app-migration.md`; 100 стран и базы — `docs/architecture/international-markets.md`.

**Работа над международными приложениями (Израиль и др.):** открывать сразу папку `global/`
(общий код в `global/packages/*`, отдельные приложения в `global/apps/*`), чтобы не грузить контекст РФ/Godot.

**Частые безопасные пуши:** перед работой — `git pull --rebase origin main`; после каждого
небольшого законченного и проверенного шага коммитить только свои файлы и сразу делать
`git pull --rebase origin main && git push`. Не переписывать чужую историю/изменения;
запрещены `--force`, `reset --hard`, `clean -fdx` и `--no-verify`.

**Безопасность (репозиторий публичный):** никогда не коммитить секреты, ключи, пароли,
токены, `.env*`, `secrets/`, keystores, `google-services.json`, `GoogleService-Info.plist`
и `DEVELOPMENT_TEAM`. Один раз включить защиту: `git config core.hooksPath tools/git-hooks`.
AGENTS.md и CLAUDE.md синхронны; для всех ИИ единый игнор — `.aiignore` (+ `.claude/settings.json`).
Сохранять российские идентификаторы, production-сервисы и пользовательские данные.

`flutter pub get` выполняется из корня workspace (`main/` для РФ/РБ; `global/` для международных).
Для российского приложения: `cd apps/russia && flutter analyze && flutter test`.
Старые `scripts/*.sh` из корня — совместимые обёртки. Новые проверки/артефакты — output/ или scratch/.
Не создавать ссылки на исходники одной страны внутри другой. App assets только своей страны;
shared пакеты не зависят от приложений.
