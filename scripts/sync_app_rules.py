# -*- coding: utf-8 -*-
"""
Sync .agents/rules/*.md (Antigravity 正本) → .cursor/rules/*.mdc (Cursor 派生)

Usage (from app repo root):
  python3 scripts/sync_app_rules.py

Or copy to repo and run:
  python3 sync_app_rules.py --root /path/to/app

Frontmatter for each .mdc is defined in FRONTMATTER below.
Edit FRONTMATTER when adding new rule files.
"""
from __future__ import annotations

import argparse
import os
import re
import sys

# rule stem (without .md) → Cursor frontmatter block
FRONTMATTER: dict[str, str] = {
    "00-doc-convention": """---
description: 知識の正本4ファイル規約（PROJECT/DEVLOG/CHANGELOG/SPEC）
alwaysApply: true
---
""",
    "10-devlog": """---
description: 開発日誌(docs/DEVLOG.md)の記録ルール
alwaysApply: true
---
""",
    "20-app-governance": """---
description: アプリ固有の開発・品質・テスト規約
alwaysApply: true
---
""",
}


def sync_app_rules(repo_root: str) -> int:
    agents_dir = os.path.join(repo_root, ".agents", "rules")
    cursor_dir = os.path.join(repo_root, ".cursor", "rules")

    if not os.path.isdir(agents_dir):
        print(f"Error: not found: {agents_dir}", file=sys.stderr)
        return 1

    os.makedirs(cursor_dir, exist_ok=True)

    agent_files = sorted(
        f for f in os.listdir(agents_dir) if f.endswith(".md") and not f.startswith(".")
    )
    if not agent_files:
        print("Warning: no .md files in .agents/rules/")
        return 0

    for agent_file in agent_files:
        stem = agent_file[:-3]
        agent_path = os.path.join(agents_dir, agent_file)
        cursor_path = os.path.join(cursor_dir, f"{stem}.mdc")

        with open(agent_path, encoding="utf-8") as f:
            raw = f.read()

        # Strip Antigravity YAML (trigger: always_on) if present
        body = raw
        ag_fm = re.match(r"^---\s*\n.*?\n---\s*\n", raw, re.DOTALL)
        if ag_fm:
            body = raw[ag_fm.end() :]

        body = body.replace(".agents/rules/", ".cursor/rules/")
        for stem_name in FRONTMATTER:
            body = body.replace(f"{stem_name}.md", f"{stem_name}.mdc")

        fm = FRONTMATTER.get(stem)
        if not fm:
            fm = f"""---
description: {stem}
alwaysApply: true
---
"""
        final = fm.rstrip() + "\n\n" + body.lstrip()

        with open(cursor_path, "w", encoding="utf-8", newline="\n") as f:
            f.write(final)

        print(f"Synced: {agent_file} → {stem}.mdc")

    print("Done.")
    return 0


def main() -> None:
    parser = argparse.ArgumentParser(description="Sync .agents/rules to .cursor/rules")
    parser.add_argument(
        "--root",
        default=os.getcwd(),
        help="App repository root (default: cwd)",
    )
    args = parser.parse_args()
    sys.exit(sync_app_rules(os.path.abspath(args.root)))


if __name__ == "__main__":
    main()
