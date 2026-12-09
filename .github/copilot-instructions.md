# Copilot Instructions — PDD Workspace

Follow [AGENTS.md](../AGENTS.md) (and `global/AGENTS.md` when editing inside `global/`).

## Layout
- `apps/russia`, `apps/belarus`, `packages/pdd_ui` — Russia & Belarus apps (independent; never cross-import).
- `global/` — lightweight standalone Flutter workspace for international apps (`global/packages/*` shared across `global/apps/*`, starting with `global/apps/israel`). Open `global/` directly when working on international apps.
- `docs/architecture/international-markets.md` — 100-country database & licensing guide.

## Safety & Frequent Pushes
- **Public repository — ZERO secrets:** Never commit API keys, tokens, passwords, `.env*`, `secrets/`, keystores, `google-services.json`, `GoogleService-Info.plist`, or Apple `DEVELOPMENT_TEAM`.
- Enable local hook once: `git config core.hooksPath tools/git-hooks`. Never use `git commit --no-verify`, `git push --force`, or `git reset --hard`.
- Push small verified steps frequently: `git pull --rebase origin main` → tests/checks → `git add <own files>` → `git commit` → `git pull --rebase origin main && git push`.
