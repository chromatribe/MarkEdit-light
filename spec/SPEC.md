# MarkEdit_forked 技術仕様書

- **バージョン**: 2026-0416-01.04
- **最終更新日**: 2026-04-16

## 1. 概要
MarkEdit_forked は、[MarkEdit](https://github.com/MarkEdit-app/MarkEdit) のコミュニティフォークです。macOS ネイティブのパフォーマンスと CodeMirror 6 の柔軟な編集機能を組み合わせた、ハイブリッド構造の Markdown エディタです。
「堅牢・安定・軽量・高速」を四大原則とし、大規模なドキュメントでもストレスのない執筆体験を提供します。

---

## 2. アーキテクチャ

### 2.1. ハイブリッド構造
- **Native 層 (MarkEditMac)**:
    - 言語: Swift 6
    - 役割: ウィンドウ管理、ファイル I/O、macOS システム連携（Writing Tools, Finder 拡張）、WKWebView の管理。
- **Web 層 (CoreEditor)**:
    - エンジン: CodeMirror 6
    - 言語: TypeScript (Vite + Yarn 4)
    - 役割: Markdown のレンダリング、エディタの状態管理、テキスト処理ロジック。

### 2.2. ブリッジ通信 (TS-GYB)
- Swift と TypeScript 間の型安全性を担保するため、`ts-gyb` ツールを用いた自動コード生成を採用。
- **Native -> Web**: `WKWebView.invoke` メソッドを介した安全な呼び出しとエラーハンドリング。
- **Web -> Native**: `EditorMessageHandler` を介したメッセージング。

---

## 3. 主要な機能と設計

### 3.1. パフォーマンス最適化
- **大規模ファイル対応**:
    - CodeMirror 6 の仮想 DOM 機能を活用。
    - ガター（行番号）の更新を Viewport（表示領域）内のヘッダー行のみに限定。
- **IPC 通信の最適化**:
    - ネイティブへの状態通知（選択行位置など）を必要最小限に抑え、未変更時の通信をスキップ。
    - 高負荷時の通知をスロットリング。
- **プレビュー機能 (Previewer)**:
    - Mermaid, Math (KaTeX), Table プレビューに専用の WebView を使用。
    - **インスタンス再利用**: ウィンドウごとに WebView を再利用し、DOM の動的更新 (`window.update`) を行うことで、メモリ消費量と起動コストを大幅に削減。

### 3.2. 堅牢化と安定性
- **クラッシュリカバリ**:
    - `WKNavigationDelegate` を活用し、Webプロセスがクラッシュ（WebContentProcessTerminated）した際に自動的にエディタを再初期化し、文書を復元。
- **ブリッジの安全性**:
    - `InvokeError` によるエラー定義の厳格化。
    - モジュールがまだロードされていない未初期化状態での呼び出しを安全にトラップ。
- **リソース管理**:
    - 観測オブジェクト (NSKeyValueObservation) やイベントモニタの確実な解放 (`deinit` 時) によりメモリリークを防止。
- **レイアウト安定性**:
    - `safeAreaInsets` 変化時の KVO 通知を即時 `needsLayout` で処理し、非同期タイミングのずれを解消。
    - 検索パネル等のアニメーション完了後に `layoutWebView()` を明示的に呼び出し、余白バグを防止。

---

## 4. 技術スタック

### 4.1. 開発言語・フレームワーク
- **Swift 6**: macOS 15.0+ 向けのネイティブ実装。
- **TypeScript**: 強力な型定義によるエディタコアの開発。
- **CodeMirror 6**: 拡張性の高いモダンなエディタコンポーネント。

### 4.2. ツール・ライブラリ
- **Vite**: 高速なフロントエンドビルドツール。
- **Yarn 4 (Berry)**: PnP モード等による安定したパッケージ管理。
- **Jest**: ユニットテストフレームワーク。
- **ts-gyb**: Swift-TS 間の型同期ツール。

---

## 5. ディレクトリ構造
- `/CoreEditor`: エディタコアの TypeScript プロジェクト。
- `/MarkEditMac`: メインの macOS アプリケーションプロジェクト。
- `/MarkEditMac/Modules`: 再利用可能なネイティブモジュール（Previewer, Statistics 等）。
- `/MarkEditKit`: 共通のロジック、拡張機能、ブリッジ定義。
- `/docs`: 技術仕様書・変更履歴（本ファイルおよび `CHANGELOG.md`）。
