---
trigger: always_on
---

# 13-agent-handoff: Cursor / Antigravity IDE 間の引き継ぎ

自社プロダクト開発で IDE を切り替えるとき、PMPM 司令塔の Handoff を共有ハブとする。

## 0. 自律動作（必須）
- **作業開始時**: PMPM `00_Management/Agent_Handoff.md` を読んでから着手する。
- **作業終了時**（IDE切替・セッション終了・未完了タスクあり）: 同上ファイルを更新する（Project・Branch・触ったファイル・Next）。

**正本パス**: `/Users/cocone/Library/CloudStorage/GoogleDrive-ivis.klain@chromatri.be/マイドライブ/0000_🤖AI/00_PMPM/00_Management/Agent_Handoff.md`

## 1. 書く内容（50行以内）
- **Last Active**: Cursor / Antigravity (日時)
- **Status**: どこまで完了・何で詰まっているか
- **Next Actions**: 次にやることとファイルパス

## 2. 補足
- 技術判断の正本は `docs/DEVLOG.md`（`00-doc-convention` / `10-devlog`）。Handoff に長文を書かない。
- 相手 IDE のチャット全文は参照しない。不足時のみ transcript をピンポイント参照。
