# MarkEdit アーキテクチャ解析及びリファクタリング提案

MarkEdit を「より安定的で」「より堅牢に（Modular Architecture）」「より高速に（動作も体感も）」進化させるための現状分析と、具体的なリファクタリングの方向性を提案します。

## 1. アプリケーションのハイブリッド構造の現状

MarkEditはハイブリッドアーキテクチャを採用しています：
- **ネイティブホスト (MarkEditMac):** Swift / AppKit で構築されたmacOSのシェル。
- **コアエディタ (CoreEditor):** CodeMirror 6 / TypeScript で構築されたWebベースのテキストレンダリング・編集機能。
- **通信レイヤー (WebBridge):** `MarkEditKit` / `MarkEditCore` を介して、SwiftとJavaScript間で双方向通信を行います。TypeScriptのインターフェースから `ts-gyb` を用いてSwiftのコードが自動生成されています。

この構造により、CodeMirror 6の高度なテキスト処理能力を活かしつつ、ネイティブ（AppKit）の高いパフォーマンスやmacOSのシステム統合を実現しています。

## 2. より堅牢に（Modular Architecture）するための課題と対策

### Massive View Controller (`EditorViewController`) の解体
現在、`EditorViewController` は16個以上の拡張ファイル（`+Delegate`, `+Events`, `+UI`, `+Toolbar`, `+Menu`, `+TextFinder` など）に分割されています。しかし、これらは物理的にファイルが分かれているだけで、依然として同一のクラスに状態とロジックが集中する「Massive View Controller」の状態です。

**【提案】Coordinator / Manager パターンへの移行**
単一の `EditorViewController` に依存するのではなく、責務ごとに独立したManagerやCoordinatorクラスにロジックを切り出します。
- `EditorToolbarManager`: ツールバーの構築とアクションのハンドリング。
- `EditorMenuManager`: コンテキストメニューやメインメニューの動的生成。
- `EditorSearchCoordinator`: 検索・置換UI（`findPanel` / `replacePanel`）との連携と状態管理。
これにより、ViewControllerは純粋に「Viewのライフサイクル管理」と「各Coordinatorの結びつけ」に専念でき、テストの容易性や保守性が大幅に向上します。

### モジュール化のさらなる推進
現在でも `MarkEditMac/Modules` の下で SPM (Swift Package Manager) を用いてモジュール化 (`AppKitControls`, `DiffKit`, `SettingsUI` など) が進められていますが、この方針をさらに推し進めます。ドメインごとのビジネスロジックはUIから切り離し、専用のパッケージにカプセル化することで、予期せぬ副作用を防ぎます。

## 3. より安定的するための課題と対策

### Swift 6 Strict Concurrency の徹底
MarkEditは現在、Swift 6の機能として `.enableExperimentalFeature("StrictConcurrency")` を有効にしてビルドされています。
- **データ競合の防止**: グローバル状態（`AppPreferences` や `AppRuntimeConfig`）や共有リソースにアクセスする際、スレッドセーフティが担保されているかを厳格に確認し、Actorによるカプセル化や `@MainActor` の適切な付与（例: `EditorReusePool` は既に `@MainActor` 適用済み）を継続・強化します。
- **WebBridgeの非同期処理のエラーハンドリング**: WebViewとの通信は全て非同期（`async/await`）で行われるため、非同期コンテキストでのキャンセル処理やタイムアウト時のフェイルセーフを堅牢に実装します。

## 4. より高速に（動作も体感も）するための課題と対策

### 体感速度（Perceived Performance）の最適化
現在、`EditorReusePool` という仕組みを用いて、エディタのWKWebViewをあらかじめバックグラウンドでロード・プールしておくことで、新規ドキュメントを開く際の「体感速度」を劇的に向上させています。
- **【提案】さらなる改善**: プールされたWebViewをアクティブにする際のレンダリングブロックを防ぐため、通信レイヤーで必要になる初期データの同期処理（設定データや初期コンテンツの受け渡し）を一つのペイロードにバッチ化し、ブリッジの呼び出し回数を減らすことが有効です。

### 動作速度（Execution Performance）の最適化
- **Swiftレイヤーの最適化**: 配列やコレクションの操作において、`filter { ... }.count` を `count(where:)` に置き換える、あるいはメソッドチェーン（`compactMap().forEach()`）を直接の `for-in` や `reduce(into:)` ループに置き換えることで、中間配列のアロケーション（メモリ確保）を削減し、CPUのオーバーヘッドを減らします。
- **CoreEditor (TypeScript) の最適化**: DOMのトラバーサルやクエリ（`querySelectorAll` など）はコストが高いため、特定クラスの指定（`querySelector('.cm-activeLineGutter')`）への変更や、`NodeList` をスプレッド構文 `[...]` で配列化せずに `for...of` や `.forEach` で直接反復処理を行うよう徹底します。

## まとめ・次のステップ

現状のコードベースは既に高い水準で設計されていますが、**「`EditorViewController` のリファクタリングによる責務分割」** が最も効果的で堅牢化に寄与するステップです。
まずは、ViewControllerから一部の機能（例えば「検索/置換 (TextFinder)」や「ツールバー管理」）を独立したCoordinatorクラスに抽出するリファクタリングから着手するのが安全で効果的と考えられます。