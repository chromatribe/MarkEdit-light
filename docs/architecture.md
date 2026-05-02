# Architecture Analysis & Refactoring Plan

## 現状のアーキテクチャ解析

MarkEditは以下の構成要素からなるハイブリッドアプリケーションです：

1. **CoreEditor (TypeScript/Web層)**:
   - CodeMirror 6をベースにしたエディタのコアエンジン。
   - テキストのレンダリング、編集機能、シンタックスハイライト、マルチキャレットなどを担当。

2. **WebBridge (MarkEditKit / MarkEditCore)**:
   - Web層(TypeScript)とNative層(Swift)間の通信を担うブリッジ。
   - `WKScriptMessageHandlerWithReply`を使用し、双方向の非同期通信を実現している。

3. **Modules (SPMによる内部モジュール)**:
   - `DiffKit`, `FileVersion`, `FontPicker`, `SettingsUI`, `Statistics`, `TextCompletion`などの独立した機能モジュール群。
   - UIコンポーネントや特定機能が分離され、堅牢性を高めている。

4. **MarkEditMac (Native/AppKit層)**:
   - ホストアプリケーション。
   - `EditorViewController`と`EditorDocument`が中心となっているが、ここに責務が集中している（Massive View Controller / Massive Document 問題）。

### 課題とボトルネック
- **Massive View Controller**: `EditorViewController`が多くの拡張機能（`+Menu`, `+Toolbar`, `+Delegate`, `+UI`など、合計16以上のファイル）で構成されており、UI管理、WebBridge通信、ドキュメント操作、メニュー制御などの責務が混在している。
- **Massive Document**: `EditorDocument`も、ファイルの読み書き、バージョン管理（FileVersion）、スクリプティングなど多岐にわたる処理を持っている。
- **パフォーマンス**: 複数の責務が一つのコントローラに集中しているため、状態管理が複雑化し、メモリ使用量や体感パフォーマンス（特に大規模ファイルや複雑なUI遷移時）に影響を与える可能性がある。

## リファクタリング戦略

「より安定的で」「より堅牢に（Modular Architecture）」「より高速に（動作も体感も）」という目標に向けたアプローチ：

### 1. 堅牢性（Modular Architecture）の向上
- **Coordinatorパターンの導入**: 画面遷移や特定機能（例：Text Finder、Preview、Statistics）のフロー管理を`EditorViewController`から専用のCoordinatorやManagerクラスに分離する。
- **責務の分離（Separation of Concerns）**:
  - `EditorViewController`の拡張として実装されている機能（Toolbar, Menu, FindPanel等）を、独立したコントローラやデータソース/デリゲートクラスとして抽出する。
  - 例：`EditorToolbarController`、`EditorMenuManager`。
- **ドキュメントの責務整理**: `EditorDocument`から、ファイルのエンコーディング処理やエクスポート処理（Pandoc等）を独立したワーカークラスに委譲する。

### 2. 安定性の向上
- **依存性注入（Dependency Injection）**: シングルトンや密結合な状態アクセスを減らし、モジュールごとの独立したテストを容易にする。
- **状態管理の明確化**: `EditorViewController`内に散在する状態（`hasFinishedLoading`, `hasBeenEdited`, パネルの表示状態など）を、一つのステートオブジェクト（例：`EditorState`）にまとめるか、ViewModelを導入する（MVVMへの移行）。

### 3. 高速化（動作も体感も）の向上
- **Swift 6 パフォーマンス最適化**: メモリから指示されているように、`filter { ... }.count` を `count(where:)` に置き換えるなどのSwift 6固有の最適化を適用する。
- **非同期処理の見直し**: `EditorViewController`でのWKWebViewの初期化やスクリプトインジェクションのタイミングを最適化し、エディタの起動速度（TTR: Time to Ready）を改善する。
- **中間配列の削減**: コレクション操作において、`compactMap().forEach()` のようなチェーンを単一の `for-in` や `reduce(into:)` にリファクタリングしてアロケーションを減らす。

## プラン

1. **アーキテクチャドキュメントの作成と提案**:
   - 上記の分析結果をユーザーに提示し、リファクタリングの方向性（MVCからの脱却、責務の分離）について合意を得る。

2. **静的解析とボトルネックの特定**:
   - Swift 6の最適化ポイント（`filter.count`など）を検索・特定し、パフォーマンス改善のクイックウィンを実施する。

3. **`EditorViewController` の分割（フェーズ1: 機能マネージャーの抽出）**:
   - まずは安全に抽出できる部分（メニュー構成やツールバー管理など）を別クラスに分離する。

4. **テストと検証**:
   - リファクタリングごとにビルド・テストを実行し、リグレッションがないことを確認する。
