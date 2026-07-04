# PROJECT: MarkEdit-light — 設計思想と開発の北極星

> 変更履歴: [docs/CHANGELOG.md](docs/CHANGELOG.md) / 仕様: [spec/SPEC.md](spec/SPEC.md) / 日誌: [docs/DEVLOG.md](docs/DEVLOG.md)

## 🎯 北極星

[MarkEdit](https://github.com/MarkEdit-app/MarkEdit) フォーク。macOS ネイティブのパフォーマンスと CodeMirror 6 を組み合わせたハイブリッド Markdown エディタ。

## 🧭 設計原則

**堅牢・安定・軽量・高速** — 大規模ドキュメントでもストレスのない執筆体験。

## ⚖️ 主要な意思決定

| 決定 | 理由 |
| --- | --- |
| Swift 6 + CodeMirror 6 ハイブリッド | ネイティブ I/O と Web エディタの強みを分離 |
| `ts-gyb` ブリッジ | Swift ↔ TS の型安全な IPC |

## 🔗 集合知ハブ

PMPM `02_Side_Hustle/00-CHROMATRIBE/02_00_04_Products/_Hub/`
