---
trigger: always_on
---

# 00-doc-convention: 知識の正本（4ファイル）

このリポジトリの知識は **A層4ファイル** にのみ正本を置く。役割を混ぜない。

| 層 | ファイル | 書くこと |
| --- | --- | --- |
| 設計思想 | `PROJECT.md` | なぜ・どこへ・原則・主要な意思決定(why) |
| 開発日誌 | `docs/DEVLOG.md` | 思考/やった/失敗/成功/決めた（降順） |
| 変更履歴 | `docs/CHANGELOG.md` | リリース単位の変更 |
| 仕様 | `spec/SPEC.md`（＋`spec/history/`） | 現行仕様と変遷 |

**禁止**: `IMPLEMENTATION_PLAN.md` / `CLAUDE.md` / `GEMINI.md` を正本にしない。

詳細規約: PMPM `02_00_04_Products/_Hub/DOC_CONVENTION.md`
