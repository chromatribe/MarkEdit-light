---
trigger: always_on
---

# 10-devlog: 開発日誌の記録

意味のある作業をしたら、**終了時に `docs/DEVLOG.md` の先頭へ1エントリ追記**する。

## エントリ型

```markdown
## YYYY-MM-DD | 見出し
- 🧠 思考: なぜ / 前提
- 🔨 やった: 実際の作業
- ❌ 失敗: ハマった点（原因まで）
- ✅ 成功: 効いた点
- 🧭 決定: 恒久決定（重要なら PROJECT.md へ昇格）
- 🔗 参照: commit / docs/CHANGELOG.md / spec/SPEC.md
```

## 注意

- 日誌は `docs/DEVLOG.md` のみ。`docs/CHANGELOG.md` に作業日誌を書かない。
- 変更履歴・仕様は `docs/CHANGELOG.md` / `spec/SPEC.md` に書き、DEVLOG からはリンク参照（二重化しない）。
- frontmatter の `updated:` を更新する。

集合知ハブ: PMPM `02_00_04_Products/_Hub/`
