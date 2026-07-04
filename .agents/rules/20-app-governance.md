---
trigger: always_on
---

# 20-app-governance: MarkEdit-light 開発規約

## 概要

MarkEdit フォーク。Native (Swift 6) + Web (CodeMirror 6 / TypeScript)。詳細仕様は `spec/SPEC.md`。

## 開発原則

- 堅牢・安定・軽量・高速
- `ts-gyb` による Swift ↔ TS 型安全ブリッジを維持
- 大規模ファイル: CodeMirror 6 仮想 DOM、IPC 最適化

## ドキュメント

- リリース変更: `docs/CHANGELOG.md`（Keep a Changelog）
- 仕様更新: `spec/SPEC.md` + 必要なら `spec/history/`
- 作業日誌: `docs/DEVLOG.md`（`10-devlog`）

## その他

- コミュニケーションは日本語
- フォーク upstream: MarkEdit-app/MarkEdit
