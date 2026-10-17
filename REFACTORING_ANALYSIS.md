# MarkEdit アプリケーション構造解析とリファクタリングの方向性

本ドキュメントは、MarkEditの現在のアプリケーション構造を解析し、「より安定的」「より堅牢（モジュラーアーキテクチャ）」「より高速（動作・体感）」という3つの目標を達成するためのリファクタリングの方向性を提案するものです。

## 1. 現在のアプリケーション構造（Hybrid Architecture）

MarkEditは、パフォーマンスの高いWeb技術とネイティブなmacOS体験を融合させたハイブリッドアーキテクチャを採用しています。

1. **CoreEditor (Web / TypeScript / CodeMirror 6)**
   - テキストのレンダリング、シンタックスハイライト、マルチカーソル、折りたたみなどの高度なエディタ機能を提供します。
   - ViteとYarn 4によるビルドシステムを採用し、高速な動作を目指して最適化されています。
2. **MarkEditMac (Swift / AppKit)**
   - macOSのネイティブホストアプリであり、ウィンドウ管理、ショートカット、設定画面、ネイティブUI（検索パネルなど）を担当します。
3. **MarkEditKit / MarkEditCore (WebBridge)**
   - SwiftとJavaScript間の双方向通信を担うブリッジ層です。
   - `ts-gyb`を使用してTypeScriptインターフェースからSwiftコードを自動生成し、型安全な通信を実現しています。
4. **MarkEditMac/Modules (ローカルSwift Packages)**
   - アプリケーションの特定のビジネスロジックやUIコンポーネント（FontPicker, TextCompletion, DiffKitなど）を独立したモジュールとして分離しています。

---

## 2. 目標に向けた改善提案

### A. より安定的で (Stability)

現在のハイブリッド構造では、ネイティブとWebの通信エラーや非同期処理の競合がバグの温床になりがちです。

- **厳格な並行処理（Strict Concurrency）の徹底:**
  Swift 6.0の機能を活かし、`.enableExperimentalFeature("StrictConcurrency")` を完全に満たすようにコードベースをリファクタリングし、スレッドセーフティを保証します。
- **WebView通信のテストカバレッジ向上:**
  `WKWebView`の拡張やオーバーライドを活用し、成功・失敗両方のパス（`InvokeError.evaluateError`など）をシミュレートするテストを充実させます。
- **入力エッジケースの安全な処理:**
  CoreEditor内でのカーソル位置やドキュメント範囲の計算（`anchorAtPos`など）をより堅牢にし、無効なインデックスによるクラッシュやフリーズを防止します。

### B. より堅牢に（Modular Architecture）

すでに `MarkEditMac/Modules` を用いたモジュラー化が進んでいますが、ネイティブアプリの中核にまだ「Fat / Massive ViewController」の傾向が見られます。

- **Massive View Controller (EditorViewController) の解体:**
  現在、`EditorViewController` は多数のExtension (`+Completion`, `+Menu`, `+Toolbar` 等) に分割されていますが、状態管理がViewControllerに集中しています。これをさらに推し進め、各機能を独立したManagerクラスやCoordinator（例: `EditorToolbarManager` のような設計パターン）に抽出し、ViewController自体を軽量化します。
- **モジュール間の依存関係の明確化:**
  Swift Package Manager (SPM) のローカルパッケージ（Modules）をさらに活用し、Main Target (`MarkEditMac`) への依存を逆転（Dependency Injection）させることで、各モジュールを完全に独立してテスト可能な状態にします。
- **CoreEditorプラグインの疎結合化:**
  CodeMirrorの拡張機能も機能ごとに完全に分離し、設定や機能のON/OFFが他の機能に影響を与えないようにします。

### C. より高速に（動作も体感も / Performance）

MarkEditはすでに10MB以上のファイルも扱うことができますが、さらなる最適化の余地があります。

- **DOM操作とJavaScriptの最適化 (CoreEditor):**
  - 中間配列の生成を避けるため、スプレッド構文 `[...]` ではなく `for...of` や `NodeList.forEach` を直接使用します。
  - `querySelectorAll` の後に `.find()` を使用する $O(N)$ の走査を避け、より限定的なCSSセレクタ（`.cm-activeLineGutter` など）を用いた `querySelector` を優先します。
- **Swiftでの高階関数の見直し (MarkEditMac):**
  - Swift 6.0のパフォーマンス最適化を活かし、`filter { ... }.count` を `count(where:)` に置き換えます。
  - 複数回の中間配列アロケーションを伴うチェーン（例: `compactMap().forEach()`）を、単一パスのループ（`for case let`, `for-in`, `reduce(into:)`）にリファクタリングしてメモリオーバーヘッドを削減します。
- **体感速度（Perceived Performance）の継続的向上:**
  - `EditorReusePool` による `EditorViewController` と `WKWebView` のウォームアップ（事前生成）ロジックを最適化し、さらに起動時間と新規ドキュメントを開く速度を短縮します。
  - レイアウトトリガー（`editor.coordsAtPos()` など）を必要最小限に抑え、リフロー/リペイントコストを削減します。

---

## 3. 次のステップ

この分析に基づき、以下のいずれかの具体的なリファクタリングタスクに着手することが可能です。どの部分から取り組むか、ご指示をお願いいたします。

1. **Massive View Controllerの解体:** `EditorViewController` から特定の責務（例: メニュー管理、プレビュー管理）を専用のManagerクラスに抽出する。
2. **Swiftパフォーマンス最適化:** コレクション操作（`filter`, `compactMap` など）の最適化を行い、不要なメモリアロケーションを削減する。
3. **CoreEditorのDOM操作最適化:** TypeScript側のDOMクエリとループ処理をリファクタリングし、パフォーマンスを改善する。
