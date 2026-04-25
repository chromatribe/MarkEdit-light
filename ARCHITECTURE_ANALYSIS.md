# MarkEdit Architecture & Refactoring Analysis

## 1. 概要 (Overview)
MarkEditは、軽量・高速でありながらネイティブな操作感を提供するmacOS向けMarkdownエディタです。
現在のアーキテクチャはハイブリッド構成をとっており、次のように責務が分担されています。

- **MarkEditMac (Swift/AppKit):**
  - アプリケーションのホストとなるネイティブUI (ウィンドウ管理、メニュー、ファイル入出力など)。
- **CoreEditor (Web/TypeScript/CodeMirror 6):**
  - 実際のテキストのレンダリングおよびエディタ固有の高度な機能 (マルチキャレット、コードフォールディングなど)。
- **WebBridge (MarkEditKit/MarkEditCore):**
  - Swift層とJavaScript(TypeScript)層の間の通信レイヤー。

本分析では、「より安定的」「より堅牢（Modular Architecture）」「より高速（動作・体感）」という目標に向けた現状の課題とリファクタリング方針を提案します。

## 2. 現状の課題 (Current Issues)

### A. Massive View Controller (MVC) の肥大化
`EditorViewController` がその名の通り非常に巨大化しており、責務過多になっています。
調査結果によると、以下の通り関連ファイル群（拡張含む）の行数も膨大です。

- `EditorViewController.swift`: 352行
- `EditorViewController+UI.swift`: 679行
- `EditorViewController+Menu.swift`: 576行
- `EditorViewController+Delegate.swift`: 427行
- 他の拡張を合わせると、**総計3,000行以上のコード**が一つのViewControllerに紐付いています。

このような状態は、状態管理の複雑化を招き、**バグの温床（安定性の低下）**や**テストの困難さ（堅牢性の低下）**の主な原因となります。

### B. ブリッジ通信 (WebBridge) の最適化とオーバーヘッド
現在、Swift側とCoreEditor(Web)側でのやり取りは `WebModuleBridge` (`bridge`) を通じて行われています。
- `EditorViewController` や `EditorDocument` などの様々な場所から直接 `bridge` が呼び出されており、Swift層とWeb層の結合度が強くなっています。
- 頻繁なブリッジ通信（例: UIやマウスイベントの細かなやり取り）は、パフォーマンスのボトルネック（体感速度の低下）につながる可能性があります。
- Swift 6.0への移行が進んでいる中で、`async/await` が利用されていますが、これらの非同期処理とUIのライフサイクルが密結合している部分があります。

### C. パフォーマンスとメモリ管理
Memory情報によれば、以下のようなパフォーマンスの課題が指摘されています：
- **Web側のO(N)トラバーサル:** `querySelectorAll` や スプレッド演算子 (`[...]`) を使った無駄な中間配列の生成。
- **Swift側の中間配列アロケーション:** `filter { ... }.count` などのチェーン呼び出し。

## 3. リファクタリング方針 (Refactoring Strategy)

### 目標 1: より堅牢な設計へ（Modular Architectureの推進）

1. **Massive View Controllerの解体 (Coordinators / Servicesの導入)**
   - `EditorViewController` からUIレイアウト以外のロジックを分離します。
   - **Bridge Coordinator:** `bridge` を通じたWeb層との通信を専門に扱うCoordinatorを作成し、ViewControllerが直接 `bridge` の詳細を知らなくて済むようにします。
   - **Menu / Toolbar Manager:** メニューやツールバーの構築・イベントハンドリングを専用のクラスに委譲します（現状の `EditorViewController+Menu.swift` などを分離）。

2. **モジュール間の依存関係の整理**
   - 現在の `MarkEditMac/Modules` ディレクトリを活用し、検索機能 (Find/Replace パネル) や 統計機能 (Statistics) などの独立したUIコンポーネントを完全に切り出します。

### 目標 2: より安定的で高速な動作へ（Performance Optimization）

1. **ブリッジ通信のバッチ処理化・削減**
   - イベント（例: `handleMouseMoved` や `handleFocusLost`）ごとに都度ブリッジ通信を行うのではなく、本当に必要なタイミングでのみステートを同期するような設計（デバウンスやスロットリング）を強化します。
   - 不要な `await` の削減や、データフェッチのキャッシュ戦略を導入します。

2. **Swift 6.0 機能の最大限の活用**
   - パフォーマンスディレクティブに従い、`filter {}.count` を `count(where:)` に置き換えるなど、配列やコレクション操作時の無駄なメモリ確保を排除します。
   - `compactMap().forEach()` などのチェーンを単一の `for-in` や `reduce(into:)` ループに最適化します。

3. **CoreEditor (TypeScript) の最適化**
   - `querySelectorAll` に依存している箇所を `document.querySelector` または直接的な `NodeList` のイテレーション (`for...of` / `.forEach`) に置き換え、DOMの走査コストを抑えます。

## 4. 次のステップ (Next Steps)
まずは以下のどの領域から着手するか、フィードバックをお願いいたします。

1. **Massive View Controllerの解体:** `EditorViewController` から特定の責務（メニュー管理やブリッジ通信など）を別クラスに切り出す。
2. **Swiftのパフォーマンス・チューニング:** 中間配列の生成 (`filter`, `compactMap`) などを特定し、最適化を行う。
3. **CoreEditor (Web) の DOM最適化:** TypeScript側のDOM操作を最適化し、体感速度を向上させる。
