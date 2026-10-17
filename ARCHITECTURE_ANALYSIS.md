# MarkEdit アーキテクチャ解析とリファクタリング提案

本ドキュメントは、MarkEditを「より安定的に」「より堅牢に（Modular Architecture）」「より高速に（動作・体感）」進化させるための構造解析とリファクタリングの方向性をまとめたものです。

## 1. 現在のアーキテクチャ概要

MarkEditは、以下のような**ハイブリッドアーキテクチャ**を採用しています。

*   **CoreEditor (Web / TypeScript / CodeMirror 6)**: 実際のテキストレンダリングと編集機能を提供。
*   **MarkEditMac (Swift / AppKit)**: macOSのネイティブなホストシェルを提供。
*   **WebBridge (MarkEditKit / MarkEditCore)**: SwiftとJavaScript（WebKit）環境間の通信レイヤー。
*   **モジュール群 (MarkEditMac/Modules)**: Swift Package Manager (SPM) を利用して、機能ごとに分割されたローカルパッケージ。

現在でも非常に軽量で高速に動作するよう設計されていますが、さらなる改善の余地があります。

---

## 2. より安定的で (Stability)

### 現状の課題: Massive View Controller
`MarkEditMac/Sources/Editor/Controllers/EditorViewController.swift` およびその多数のExtension（`+Completion`, `+Menu`, `+Toolbar`, `+UI` など）を見ると、`EditorViewController` が「Massive View Controller（肥大化したViewController）」のアンチパターンに陥りつつあります。
多くの状態（FindPanel, 補完, ツールバー, WebBridgeのデリゲートなど）を一つのクラスで管理しているため、変更による副作用が起きやすく、安定性を損なうリスクがあります。

### リファクタリング提案
*   **Coordinator / Presenterパターンの導入**: `EditorViewController` から画面遷移や特定機能のロジック（例: 検索機能 `EditorFindPanel` の管理、ツールバーの構築など）を別クラス（CoordinatorやController）に抽出します。
*   **状態管理の分離**: 状態（例えば `isReadOnlyMode`, `hasBeenEdited` などのドキュメント状態）をViewControllerからViewModelや専用のStateコンテナに分離し、単方向データフロー（Unidirectional Data Flow）に近づけることで予期せぬバグを防ぎます。
*   **Web通信の安全性向上**: `ts-gyb` によるコード生成を利用して型安全性を保っていますが、WebKitとの非同期通信のエラーハンドリング（TimeoutやCrash時のリカバリ）をさらに強化します。

---

## 3. より堅牢に (Modular Architecture)

### 現状の課題: 依存関係の整理
すでに `MarkEditMac/Modules/` に機能が分割（`FontPicker`, `Previewer`, `SettingsUI` など）されており、Modular Architectureの基礎はできています。しかし、メインアプリターゲット（`MarkEditMac`）に依然として多くのロジックが残っています。

### リファクタリング提案
*   **Core / UI / Featureの明確な階層化**:
    *   **Core**: 依存関係を持たない純粋なロジック（文字列処理、ファイルI/Oなど）。
    *   **UI Components**: `AppKitControls` などの共通UI部品。
    *   **Features**: 独立した機能ドメイン（例: 「エディタ機能」「設定機能」）。
*   **依存性の注入 (Dependency Injection)**: 各モジュールが直接シングルトン（`AppPreferences` や `AppTheme.current` など）を参照するのではなく、プロトコルを介してDIを行うようにします。これにより、各モジュールを完全に独立してユニットテストできるようになります（`ModulesTests` ターゲットの拡充）。
*   **エディタ本体のモジュール化**: `Editor/` ディレクトリ配下のコードを `MarkEditEditor` のような独立したSPMモジュールに切り出せるレベルまで疎結合化を目指します。

---

## 4. より高速に (Performance)

### 動作の高速化 (Execution Performance)
*   **Swift 6の最適化活用**: プロジェクトはSwift 6.0を使用しています。例えば `filter { ... }.count` のような中間配列を生成する処理を単一パスの `count(where: ...)` や `for-in`、`reduce(into:)` に置き換えるなど、アロケーションを削減する地道な最適化が全体の底上げに繋がります（例: 頻繁に呼ばれる Diff や文字列解析の箇所）。
*   **WebBridgeのバッチ処理**: SwiftとJS間の通信（`evaluateJavaScript`）はオーバーヘッドがあります。複数のコマンドや状態更新を一度にまとめる（バッチ化する）仕組みを導入することで、通信コストを削減できます。

### 体感速度の向上 (Perceived Performance)
*   **巨大ファイルの非同期チャンクロード**: 10MB以上の巨大ファイルを扱う際、現在も `EditorChunkLoader` で工夫されていますが、初回描画（First Paint）をさらに高速化するため、表示領域（Viewport）のデータのみを最優先でJSに渡し、残りをバックグラウンドでストリーミングする仕組みを強化します。
*   **UIスレッドの解放**: AppKitのメインスレッドで実行されている重い処理（正規表現による検索、Markdownパースなど）を、Swift Concurrency (`Task`, `actor`) を用いて徹底的にバックグラウンドに逃がし、UIのフリーズ（サクサク感の喪失）をゼロにします。
*   **WebViewのウォームアップ**: アプリ起動時や新規ドキュメント作成時に、WKWebViewの初期化に時間がかかる場合があります。非表示のWKWebViewプールを事前にウォームアップ（準備）しておくことで、ウィンドウを開く瞬間の体感速度を向上させることが可能です。

## 次のステップ
1. まずは最も影響の大きい `EditorViewController` の機能分割（Massive View Controllerの解消）から着手する。
2. DIを導入し、SPMモジュールのテストカバレッジを向上させる。
3. プロファイラ（Instruments）を用いて、ボトルネックとなっているアロケーションやBridge通信を特定し、ピンポイントで最適化を行う。