#!/usr/bin/env bash
# One-time local setup for any developer or AI environment working in global/.
set -euo pipefail

GLOBAL_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_ROOT="$(git -C "$GLOBAL_ROOT" rev-parse --show-toplevel)"

git -C "$REPO_ROOT" config core.hooksPath tools/git-hooks
chmod +x "$REPO_ROOT/tools/git-hooks/pre-commit" "$GLOBAL_ROOT/tools/setup.sh" "$GLOBAL_ROOT/tools/check_secrets.py"

echo "✓ Git pre-commit secret guard enabled ($REPO_ROOT/tools/git-hooks/pre-commit)"

cd "$GLOBAL_ROOT"
if command -v flutter >/dev/null 2>&1; then
  flutter pub get
else
  echo "ℹ 'flutter' is not in PATH — run 'flutter pub get' inside global/ after adding Flutter to PATH."
fi
