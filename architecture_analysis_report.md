# MarkEdit アーキテクチャ解析とリファクタリング提案

MarkEdit をより安定的で、堅牢（Modular Architecture）かつ高速（動作も体感も）なアプリケーションにするためのアーキテクチャ解析とリファクタリングの提案をまとめました。

## 1. 現状のアーキテクチャ概要

MarkEditはハイブリッドアーキテクチャを採用しています：

1.  **MarkEditMac (Swift / AppKit)**
    *   macOSネイティブのホストアプリケーション。ウィンドウ管理、ファイルシステムとの連携、ネイティブUI（メニュー、ツールバー）などを担当。
2.  **CoreEditor (TypeScript / CodeMirror 6)**
    *   テキストレンダリングと高度な編集機能（マルチカーソル、コードフォールディングなど）を担当するWebフロントエンド。
3.  **WebBridge (MarkEditKit / MarkEditCore)**
    *   SwiftとJavaScript間の通信（WKWebViewラッパー）を担当。`ts-gyb`を使用してTypeScriptからSwiftコードを自動生成しています。
4.  **Modules (Swift Package Manager)**
    *   `MarkEditMac/Modules/` 以下でいくつかの機能（FontPicker、DiffKit、SettingsUIなど）がモジュール化されています。

## 2. 課題の抽出

目標（安定性、堅牢性、高速化）に照らし合わせた現在の課題です。

### 2.1 堅牢性と安定性（Modular Architectureの観点）

*   **Massive View Controller 問題**:
    *   `MarkEditMac/Sources/Editor/Controllers/EditorViewController.swift` が非常に巨大になっています。16以上の拡張ファイル（`+Delegate.swift`, `+Events.swift`, `+UI.swift`, `+Toolbar.swift`など）に分割されていますが、依然として一つのクラスが多すぎる責務（通信、UI状態管理、ドキュメント操作、検索など）を負っています。これはバグの温床になりやすく、テストも困難です。
*   **WebBridge への過度な依存**:
    *   `EditorViewController` が直接 `bridge.core` などを呼び出しており、ネイティブとWeb間の結合度が高くなっています。

### 2.2 高速化（動作・体感）の観点

*   **Swift 6 パフォーマンスの最適化**:
    *   すでに Swift 6 の `StrictConcurrency` を有効化する動きが見られますが、さらにコレクション操作などでの最適化余地があります。例えば、中間配列を生成する `filter { ... }.count` や `compactMap().forEach()` のような記述が各所にある場合、シングルパスループ（`count(where:)` や `for-in`）へ置き換えることでメモリ割り当てを削減し高速化できます。
*   **DOM探索のオーバーヘッド (CoreEditor)**:
    *   `querySelectorAll` と `.find()` の組み合わせによるO(N)走査やスプレッド構文 `[...]` による中間配列の生成がパフォーマンスのボトルネックになり得ます。
*   **メモリウォームアップの活用度**:
    *   `EditorReusePool` によって `EditorViewController` や `WKWebView` のインスタンスを再利用する仕組みがありますが、このプールの効率化や、Web側での状態リセットの最適化が体感速度の鍵となります。

## 3. リファクタリング提案

これらの課題を解決し、アプリケーションを次のレベルへ引き上げるための具体的なステップです。

### フェーズ 1: EditorViewController の解体と Coordinator / Manager パターンの導入 (堅牢性・安定性の向上)

`EditorViewController` を単なる「Viewの表示」に専念させ、ロジックを分離します。

1.  **BridgeManager の導入**:
    *   `EditorViewController` から WebBridge 呼び出しのロジックを抽出し、`EditorBridgeManager` クラスを作成します。これにより、JS/ネイティブ間の通信層を抽象化します。
2.  **専用 Coordinator の作成**:
    *   メニュー操作、ツールバー状態、検索（TextFinder）、ファイルバージョン管理などをそれぞれ独立した Coordinator や Manager に委譲します（例: `EditorToolbarCoordinator`, `EditorSearchManager`）。
3.  **状態管理 (ViewModel) の導入**:
    *   UIの状態（ローディング完了か、編集されたかなど）を管理する `EditorViewModel` を導入し、データバインディングまたは Combine / async-await を用いて View を更新するようにします。

### フェーズ 2: Swift と Web のパフォーマンス・チューニング (高速化の向上)

1.  **Swift 6 最適化**:
    *   Swiftコード全体を監査し、`count(where:)` の使用や、チェーンされた高階関数のループ展開を行います。これにより、UIレンダリング時の一時的なヒープアロケーションを防ぎます。
2.  **CoreEditor の DOM アクセス最適化**:
    *   `querySelectorAll` をより限定的な `querySelector` クラス指定に変更します。
    *   NodeList を扱う際はスプレッド構文を避け、`for...of` や組み込みの `forEach` を使用してイテレーションを行います。
3.  **WKWebView メッセージングペイロードの最適化**:
    *   大きなテキスト（10MBファイルなど）をやり取りする際、フルテキストのシリアライズ・デシリアライズコストを最小限に抑えるため、差分更新やチャンク読み込み（現在ある `EditorChunkLoader` の強化）を徹底します。

### フェーズ 3: さらなるモジュール化 (Modular Architecture の推進)

1.  **機能ベースの SPM モジュール切り出し**:
    *   現在 `Main/` や `Editor/` にあるコードのうち、他のアプリでも再利用できそうなコンポーネント（例えばネイティブUIコンポーネントや特定のテキスト処理ユーティリティ）を `MarkEditMac/Modules/` に移譲し、依存関係を明確にします。
2.  **プロトコル指向の強化**:
    *   各ManagerやCoordinatorをプロトコルを通してやり取りするようにし、モックを使ったユニットテストを書きやすい構造（テストカバレッジの向上＝安定性の確保）へ移行します。

## まとめ

まずは最も効果が大きくバグを減らせる **「フェーズ 1: EditorViewController の解体」** から着手することを強くお勧めします。巨大なコントローラーを機能単位のモジュールに分割することで、将来的な機能拡張やテストが容易になり、「堅牢な Modular Architecture」への大きな一歩となります。並行して、Swift 6とDOM操作のマイクロ最適化（フェーズ2）を行うことで、目標とする「より高速な動作」を実現できます。
