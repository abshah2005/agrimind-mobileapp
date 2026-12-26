"""Supply-chain check: fail if the tree holds the malware that rewrote this repository's branches (2026-12-12,
2026-12-24; same campaign as agrimind-abdullah, see its ADR-0009).

    python tool/check_supply_chain.py                     check the working tree
    python tool/check_supply_chain.py --commit origin/x   check a commit without checking it out

Run it after every pull and BEFORE opening the folder in VS Code or building the Android app. CI runs it on every
push (.github/workflows/supply-chain.yml). It only reads files or git objects; it never runs anything from the tree.

What the attack added:
- .vscode/tasks.json with "runOn": "folderOpen" running `node .vscode/ini` (a hidden payload) when the folder is
  opened, and .vscode/settings.json with "task.allowAutomaticTasks" so VS Code does not ask;
- android/service plus a `startApi` task (hidden after thousands of spaces in android/build.gradle.kts) wired into
  `preBuild`, which starts `node service` in the background on every Android build;
- .gitignore: `.vscode/*` no longer ignored, `config.bat` ignored.
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]

BAD_FILES = (".vscode/ini", "android/service", "web-dashboard/init", "backend/utils/session.py", "init")
MARKERS = (
    re.compile(r'"runOn"\s*:\s*"folderOpen"'),
    re.compile(r"allowAutomaticTasks"),
    re.compile(r"GIT_ALL_IN_ONE"),
    re.compile(r"startApi"),
    re.compile(r"ethplorer\.io"),
    re.compile(r"eth_getTransactionByHash"),
    re.compile(r"node init"),
    re.compile(r"var z = '-[^']*';\(function\(_0x"),
)
CODE = re.compile(r"\.(dart|js|cjs|mjs|ts|py|json|kts|gradle|properties|toml|ya?ml|sh|bat|ps1|xml)$|(^|/)(ini|init|service)$")
DATA = re.compile(r"pubspec\.lock$|package-lock\.json$|\.g\.dart$|\.freezed\.dart$|(^|/)build/|google-services\.json$")
MAX_LINE = 1000  # the payloads hide after ~30,000 characters of whitespace on one line
WHITESPACE_RUN = re.compile(r"[ \t]{200,}\S")


def _files(commit: str | None) -> list[str]:
    cmd = ["git", "ls-tree", "-r", "--name-only", commit] if commit else ["git", "ls-files"]
    return subprocess.run(cmd, cwd=REPO, capture_output=True, text=True, check=True).stdout.splitlines()


def _read(path: str, commit: str | None) -> str | None:
    if commit:
        r = subprocess.run(["git", "show", f"{commit}:{path}"], cwd=REPO, capture_output=True)
        data = r.stdout if r.returncode == 0 else None
    else:
        p = REPO / path
        data = p.read_bytes() if p.is_file() else None
    if data is None or b"\0" in data[:4096]:
        return None
    return data.decode("utf-8", errors="replace")


def scan(commit: str | None = None) -> list[str]:
    files = _files(commit)
    problems = [f"malware file present: {f}" for f in BAD_FILES if f in files]
    for f in files:
        if f.startswith("docs/") or f.endswith(".md") or f == "tool/check_supply_chain.py":
            continue
        if not CODE.search(f) and f != ".gitignore":
            continue
        text = _read(f, commit)
        if text is None:
            continue
        for m in MARKERS:
            if m.search(text):
                problems.append(f"malware marker {m.pattern!r} in {f}")
        if not DATA.search(f):
            longest = max((len(line) for line in text.splitlines()), default=0)
            if longest > MAX_LINE or WHITESPACE_RUN.search(text):
                problems.append(f"suspicious long or whitespace-padded line ({longest} chars) in {f}")
        if f == ".gitignore":
            if re.search(r"(?m)^config\.bat\s*$", text):
                problems.append(".gitignore ignores config.bat (added by the malware)")
            if not re.search(r"(?m)^\.vscode/\*\s*$", text):
                problems.append(".gitignore no longer ignores .vscode/* (the malware commits .vscode tasks)")
    return problems


def main() -> None:
    ap = argparse.ArgumentParser(description="Fail if the tree holds the malware seen in this repository")
    ap.add_argument("--commit", help="check this commit's tree from git objects instead of the working tree")
    a = ap.parse_args()
    problems = scan(a.commit)
    where = a.commit or "working tree"
    if problems:
        print(f"SUPPLY-CHAIN CHECK FAILED ({where}). Do not open it in VS Code or build the Android app.")
        for p in problems:
            print("  -", p)
        sys.exit(1)
    print(f"Supply-chain check passed ({where}).")


if __name__ == "__main__":
    main()
