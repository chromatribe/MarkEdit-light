# MarkEdit アプリケーション構造解析とリファクタリング計画

## 1. アプリケーションの現状と課題 (Analysis)
現在の MarkEdit は以下のハイブリッドアーキテクチャで構成されています。
- **CoreEditor (Web/TypeScript/CodeMirror 6):** テキストレンダリングと編集機能
- **MarkEditMac (Swift/AppKit):** ネイティブの macOS ホストシェル
- **WebBridge (MarkEditKit/MarkEditCore):** Swift と JavaScript 環境間の双方向通信レイヤー

このアーキテクチャにより、Markdown エディタとしての高いパフォーマンス（高速なパースとレンダリング）を実現しています。また、`EditorReusePool` を用いて `EditorViewController` や `WKWebView` を事前ロードすることで、ユーザーの体感速度（ドキュメントを開く速度）を大幅に向上させています。

しかし、Swift（AppKit）側の主要なビューコントローラである `EditorViewController` において、**Massive View Controller（巨大なビューコントローラ）** のアンチパターンが発生しています。
現在、`EditorViewController` は Toolbar, Menu, Find, Replace, Completion など多数の機能ごとに Extension ファイルとして分割されていますが、これらは物理的なファイル分割に過ぎず、すべて同一のクラスにロジックが集中しています。これにより、以下のような問題が生じています。
- **安定性の低下:** 一つの機能の変更が他の機能に影響を与えるリスクが高い。
- **堅牢性（モジュール性）の不足:** 各UIコンポーネントが密結合しており、単体テストや再利用が困難。
- **Swift 6.0 への対応課題:** Strict Concurrency (`.enableExperimentalFeature("StrictConcurrency")`) に準拠するためには、状態管理とアクター（`@MainActor`）の境界を明確にする必要があります。

## 2. リファクタリングの方針と目標 (Goals)

ユーザーの要望にお応えするため、以下のアプローチで改善を進めます。

### 2-1. より安定的で堅牢なアーキテクチャへ (Modular Architecture)
- **Manager クラスへの抽出:** `EditorViewController` から役割ごとにクラスを分離します。例えば、ツールバーの管理、メニューの管理、検索・置換UIの管理など、専用の Manager クラスを作成します。
- **状態と依存の分離:** 抽出した Manager クラスには `@MainActor` を付与し、`EditorViewController` への参照は `weak` で保持することで、循環参照を防ぎつつ Swift 6.0 の Strict Concurrency に準拠させます。
- **動的アクセスの活用:** Window や特定ビューへのアクセスは、直接プロパティとして保持するのではなく、View Controller 経由で動的に取得する設計とし、ウィンドウキャッシュのバグを防ぎます。

### 2-2. より高速に（動作と体感の向上） (Performance)
- **メモリ管理の最適化:** クラスを適切に分割することで、メモリの保持期間を明確にし、メモリリークのリスクを低減します。
- **無駄な処理の削減:** Swift 側のコレクション操作において、`filter { ... }.count` ではなく `count(where:)` を使用するなど、中間配列の生成を抑えるパフォーマンス最適化を徹底します。
- **UIループの最適化:** Manager クラスでイベントや更新処理を独立して管理することで、メインスレッドへの不要な負荷を減らします。

## 3. 実行計画：第一歩としての Toolbar 分離

今回の対応として、手始めに「ツールバー関連のロジック」を分離します。

1. **`EditorToolbarManager` の新設:**
   `MarkEditMac/Sources/Editor/Controllers/EditorToolbarManager.swift` を作成し、`NSToolbarDelegate` やツールバーアイテムの構築ロジックを移動します。
2. **メモリ制約の遵守:**
   アイテムのアクションはオプショナルなインスタンスではなく、View Controller の明示的なクラスタイプ (`#selector(EditorViewController.gotoHeader(_:))`) を使用し、アイコンの正規化ロジック（Liquid Glass 判定、サイズ15.0 / Bold 14.0指定）も正確に移植します。
3. **`EditorViewController` のスリム化:**
   `EditorViewController+Toolbar.swift` はアクション等の最低限の記述のみを残し、Toolbar Delegate としての役割を Manager に移譲します。

この第一歩により、モジュラーアーキテクチャへの移行（堅牢化と安定化）を実現し、今後の拡張を安全に行える基盤を構築します。
