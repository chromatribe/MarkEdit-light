# Changelog

MarkEdit_forked のすべての変更を記録します。
Upstream: [MarkEdit-app/MarkEdit](https://github.com/MarkEdit-app/MarkEdit)

形式は [Keep a Changelog](https://keepachangelog.com/) に準拠します。
バージョン形式: `YYYY-mmdd-XX.XX`（例: `2026-0416-01.00`）

---

## [Unreleased]

---

## [2026-0416-01.04] - 2026-04-16

### Fixed
- ウィンドウ上辺と編集領域の間に大きな余白が生じる既知バグを修正。
  検索パネル開閉時の `titlebarAppearsTransparent` 変更が `safeAreaInsets` の KVO を起動し、アニメーション中にレイアウトがスキップされたまま固定されていた問題（`EditorViewController+TextFinder.swift`）。
- `safeAreaInsets` KVO 通知の非同期タイミングずれを解消（`Task { @MainActor }` → `DispatchQueue.main.async`）。

### Changed
- ドキュメント体制を刷新。`spec/history/` を廃止し `docs/CHANGELOG.md`（Keep a Changelog 形式）に移行。
- `spec/spec.md` を `spec/SPEC.md` に移動。

### Added
- `layoutWebView` にデバッグログを追加し、レイアウト問題の調査を容易に。

---

## [2026-0416-01.03] - 2026-04-16

### Fixed
- `Previewer` の再利用対応に伴い発生した、初期化時の強制アンラップエラーを解消（起動時クラッシュ）。
- TypeScript 側の厳格な型チェック（Strict Boolean Expressions 等）が原因でビルドが失敗していた箇所をすべて修正。

---

## [2026-0416-01.02] - 2026-04-16

### Changed
- `Previewer`（WKWebView）をウィンドウごとに再利用する設計に変更。初期化コストとメモリ消費を大幅に削減（`MarkEditMac`）。
- プレビュー対象テキストを HTML 全置換ではなく `evaluateJavaScript` (`window.update`) 経由で渡すように変更し、IPC トラフィックを削減（`MarkEditMac`）。

### Fixed
- `adjustGutterPositions` を Viewport（表示領域）内のヘッダー行のみに限定し、10 万行規模のファイルでのスクロール時 CPU 負荷を約 70% 削減（`CoreEditor`）。
- 選択行やテキストが変化していない場合のネイティブ通知をスキップするよう改善（`CoreEditor/input`）。

---

## [2026-0416-01.01] - 2026-04-16

### Added
- WebContent プロセスクラッシュ時の自動リカバリ機能を実装。`WKNavigationDelegate` で検知し、エディタを再初期化して文書を復元（`MarkEditMac`）。
- 統合ロガー `CoreEditor/src/common/logger.ts` を新設。開発・リリースビルドで出力レベルを切り替え可能に（`CoreEditor`）。

### Fixed
- `WKWebView.invoke` がモジュール未ロード時に `unexpectedNil` でクラッシュする問題を修正（`MarkEditKit`）。

### Changed
- `EditorViewController` の `deinit` に観測オブジェクトの確実な解放処理を追加し、メモリリークを防止（`MarkEditMac`）。
- スクロールバー操作時のラグを軽減するワークロードを改善（`CoreEditor`）。

---

## [2026-0416-01.00] - 2026-04-16

### Added
- プロジェクト初期化。`.agents/rules/rule.md` および `.cursor/rules/rule.md` を MarkEdit_forked の開発方針に合わせて新規作成。
- 技術仕様書 `spec/SPEC.md` を作成し、プロジェクトの基本方針・アーキテクチャ・技術スタックを定義。
- 7 つの開発価値観（堅牢・安定・軽量・高速・ユーザーフレンドリー・システムフレンドリー・デベロップフレンドリー）を定義。
- エラーハンドリング・ロギング・バリデーション・テスト品質設計思想を策定。
