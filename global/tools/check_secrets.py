#!/usr/bin/env python3
"""Secret, credential, signing-file, and oversized-file guard for pdd-global.

Usage:
  python3 tools/check_secrets.py --staged   # pre-commit hook (checks staged files/diffs)
  python3 tools/check_secrets.py --all      # CI check (checks all git-tracked files)
"""

import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

MAX_FILE_BYTES = 50 * 1024 * 1024  # 50 MB (GitHub hard warning/reject threshold)

FORBIDDEN_PATH_RE = re.compile(
    r"(^|/)secrets/"
    r"|(^|/)\.wrangler/"
    r"|(^|/)\.env($|\.)"
    r"|\.(jks|keystore|pem|p12|p8|key|mobileprovision)$"
    r"|(^|/)key\.properties$"
    r"|(^|/)google-services\.json$"
    r"|(^|/)GoogleService-Info\.plist$"
    r"|service[_-]?account.*\.json$"
    r"|credentials.*\.json$"
    r"|\.private\.json$",
    re.IGNORECASE,
)

# High-confidence secret token patterns
SECRET_PATTERNS = [
    ("Google API key", re.compile(r"AIza[0-9A-Za-z_-]{30,}")),
    ("Google OAuth secret", re.compile(r"GOCSPX-[0-9A-Za-z_-]{15,}")),
    ("Google refresh token", re.compile(r"1//[0-9A-Za-z_-]{30,}")),
    ("Google access token", re.compile(r"ya29\.[0-9A-Za-z_-]{30,}")),
    ("Telegram bot token", re.compile(r"\b[0-9]{8,10}:AA[0-9A-Za-z_-]{30,}\b")),
    ("Meta/Facebook token", re.compile(r"\bEAA[0-9A-Za-z]{40,}\b")),
    ("OpenAI / Anthropic key", re.compile(r"\bsk-(?:proj-|ant-|live-)?[A-Za-z0-9_-]{24,}\b")),
    ("GitHub token", re.compile(r"\b(?:ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{30,}\b")),
    ("GitHub fine-grained PAT", re.compile(r"\bgithub_pat_[A-Za-z0-9_]{30,}\b")),
    ("AWS Access Key ID", re.compile(r"\bAKIA[0-9A-Z]{16}\b")),
    ("Stripe secret key", re.compile(r"\b(?:sk|rk)_live_[0-9A-Za-z]{20,}\b")),
    ("Slack token", re.compile(r"\bxox[baprs]-[0-9A-Za-z-]{20,}\b")),
    ("Private key block", re.compile(r"-----BEGIN (?:RSA |EC |OPENSSH |DSA |PGP )?PRIVATE KEY-----")),
    ("Hardcoded Apple DEVELOPMENT_TEAM", re.compile(r"\bDEVELOPMENT_TEAM\s*=\s*[A-Z0-9]{8,}\b")),
]

HARDCODED_ASSIGN_RE = re.compile(
    r"""(?i)\b(password|passwd|api_?key|secret|client_secret|access_token|private_key)\b\s*[:=]\s*['"]([^\s'"]{8,})['"]"""
)

SAFE_VALUE_HINTS = re.compile(
    r"(?i)(example|placeholder|your_|changeme|dummy|test_|sample|fromEnvironment|process\.env|os\.environ|getenv|dart-define|env\.|\$\{)"
)

BINARY_EXTS = {
    ".ttf", ".otf", ".png", ".jpg", ".jpeg", ".webp", ".ico", ".gif",
    ".mp3", ".wav", ".mp4", ".mov", ".webm", ".zip", ".gz", ".jar", ".pdf",
}

# Files that define scanner rules/tests themselves are exempt from content-pattern self-triggers
SELF_EXEMPT = {
    "tools/check_secrets.py",
    "tools/test_check_secrets.py",
    "global/tools/check_secrets.py",
    "global/tools/test_check_secrets.py",
}


def scan_path(rel_path: str) -> list[str]:
    issues = []
    norm = rel_path.replace("\\", "/")
    if FORBIDDEN_PATH_RE.search(norm):
        issues.append(f"Forbidden secret/signing file path: {norm}")
    return issues


def scan_lines(rel_path: str, lines: list[str]) -> list[str]:
    norm = rel_path.replace("\\", "/")
    if norm in SELF_EXEMPT:
        return []
    if Path(norm).suffix.lower() in BINARY_EXTS:
        return []

    issues = []
    for line_no, line in enumerate(lines, 1):
        if "secret-scan:ignore" in line:
            continue
        for label, pat in SECRET_PATTERNS:
            if pat.search(line):
                issues.append(f"{norm}:{line_no}: {label}")
        m = HARDCODED_ASSIGN_RE.search(line)
        if m and not SAFE_VALUE_HINTS.search(line):
            issues.append(f"{norm}:{line_no}: Hardcoded credential assignment ({m.group(1)})")
    return issues


def git_lines(cmd: list[str]) -> list[str]:
    res = subprocess.run(cmd, capture_output=True, text=True, check=True)
    return [line for line in res.stdout.splitlines() if line.strip()]


def check_staged() -> list[str]:
    issues = []
    staged = git_lines(["git", "diff", "--cached", "--name-only", "--diff-filter=ACM"])
    for rel in staged:
        issues.extend(scan_path(rel))
        p = Path(rel)
        if p.is_file() and p.stat().st_size > MAX_FILE_BYTES:
            issues.append(f"File exceeds 50 MB limit: {rel} ({p.stat().st_size // (1024*1024)} MB)")
        if rel in SELF_EXEMPT or p.suffix.lower() in BINARY_EXTS:
            continue
        if p.is_file():
            try:
                content = p.read_text(encoding="utf-8", errors="ignore").splitlines()
            except OSError:
                continue
            issues.extend(scan_lines(rel, content))
    return issues


def check_all(prefix: str = "") -> list[str]:
    issues = []
    cmd = ["git", "ls-files"]
    if prefix:
        cmd.append(prefix)
    tracked = git_lines(cmd)
    for rel in tracked:
        issues.extend(scan_path(rel))
        p = Path(rel)
        if p.is_file() and p.stat().st_size > MAX_FILE_BYTES:
            issues.append(f"File exceeds 50 MB limit: {rel} ({p.stat().st_size // (1024*1024)} MB)")
        if rel in SELF_EXEMPT or p.suffix.lower() in BINARY_EXTS:
            continue
        if p.is_file():
            try:
                content = p.read_text(encoding="utf-8", errors="ignore").splitlines()
            except OSError:
                continue
            issues.extend(scan_lines(rel, content))
    return issues


def main() -> int:
    parser = argparse.ArgumentParser(description="Check staged or tracked files for leaked secrets.")
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--staged", action="store_true", help="Scan staged files (pre-commit).")
    group.add_argument("--all", action="store_true", help="Scan all git-tracked files (CI).")
    group.add_argument("--prefix", help="Scan git-tracked files under a directory prefix (e.g. global/).")
    args = parser.parse_args()

    if args.staged:
        issues = check_staged()
    elif args.prefix:
        issues = check_all(args.prefix)
    else:
        issues = check_all()
    if issues:
        sys.stderr.write("SECRET SCAN FAILED — commit/push blocked:\n")
        for issue in issues:
            sys.stderr.write(f"  ✗ {issue}\n")
        sys.stderr.write("\nMove secrets to env vars / --dart-define / local gitignored secrets/.\n")
        return 1

    print("OK: secret scan passed (0 issues).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
