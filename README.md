# CreateNewMD (macOS)

macOS上で動作する、任意の場所（最前面のFinderや指定フォルダ等）に即座に新規テキストファイルや Markdown（`.md` / `.txt`）を作成し、お好みのエディタで自動的に開くためのユーティリティアプリ＆CLIツールです。

## 特徴

- **素早いファイル作成**: ホットキー（キーボードショートカット）やメニューバーアイコンからワンクリック・ワンプッシュで新規ファイルを作成できます。
- **最前面のFinderを検知**: `--front-finder` オプションにより、いま開いているFinderのフォルダ（もしくはデスクトップ）にファイルを自動生成します。
- **テンプレート管理**: 設定アプリ（UI）から複数のテンプレートを管理。記事作成用の YAML フロントマター付きの Markdown など、用途に合わせて作成できます。
  - `{{fileName}}`（ファイル名）
  - `{{date}}`（現在の日時・ISO8601等）などの変数が利用可能。
- **指定エディタで即時オープン**: VS Code や TextEdit など、ファイル作成直後に開くアプリケーションを指定できます。
- **柔軟なファイル設定**:
  - デフォルトの拡張子 (`.md`, `.txt`, 任意)
  - 命名ルール（タイムスタンプ付き `note-YYYYMMDD_HHMM`, カスタムプレフィックス連番 `new-1` など）
  - 文字コード（UTF-8, Shift-JIS, UTF-16）と改行コード（LF, CRLF）の任意指定
  - ファイル名衝突時の挙動（連番付与、上書き、スキップ）

## インストール方法

本プロジェクトは2つの実行モジュール（CLI と Mac アプリ）で構成されています。

### 1. ビルド
リポジトリをクローン後、Swift Package Manager でビルドしてください。

```bash
swift build -c release
```

### 2. 配置
`.build/release/` フォルダの中に生成された以下のバイナリ＆アプリを利用します。

- **`CreateNewMD.app`** (Macアプリ・設定画面およびメニューバー用)
- **`create-md`** (CLIツール本体)

これらを「アプリケーションフォルダ」や、パスの通った `/usr/local/bin` 等に配置します。
（本プロジェクトフォルダ内でそのままご使用いただくことも可能です）

## 使い方

### ▶️ 設定アプリとメニューバー常駐
`CreateNewMD.app` をダブルクリックして起動します。
初回起動時に「一般」「テンプレート」「詳細」のタブ画面が開き、初期設定を行えます。

「メニューバーにアイコンを表示」をオンにしておくと、Macの画面右上のメニューバーにアイコンが常駐し、いつでも設定の呼び出しや「ファイル生成」が可能になります。

### ▶️ CLI からの実行
ターミナルやスクリプトから以下のように実行できます。

```bash
# カレントディレクトリにデフォルト設定のファイルを作成
./create-md

# Finderの最前面ウィンドウに作成
./create-md --front-finder

# 拡張子やテンプレートを特別に指定して作成し、無理やりデフォルトエディタで開く
./create-md --path ~/Documents --template "Article" --ext txt --open
```

### グローバル・ショートカットの登録（おすすめ）
Mac のどの画面にいても、キーボードショートカット一発で「最前面のフォルダに Markdown を生成・エディタを起動」できるようにするには、macOS 標準の Automator を使用します。

1. **Automator** を開き、「**クイックアクション**」を新規作成します。
2. ワークフローの設定を「**入力なし**」「検索対象: **すべてのアプリケーション**」にします。
3. 左側のリストから「**AppleScriptを実行**」を追加し、以下のコードを記述します。

```applescript
on run {input, parameters}
    -- CLI のパス（ご自身の配置パスに変更してください）
    set cliPath to "/Users/ryota/Desktop/dev/Create-New-Markdown-File/create-md"
    set cmd to cliPath & " --front-finder"
    
    try
        do shell script cmd
    on error errMsg
        display alert "ファイル作成エラー" message errMsg
    end try
    
    return input
end run
```

4. 保存し（例: `新規Markdown作成`）、**システム設定 > キーボード > キーボードショートカット... > サービス (一般)** から、お好きなショートカットキー（`Cmd + Option + M` など）を割り当てます。

---

## アーキテクチャ

このプロジェクトは Swift 5.9 以上で構成されており、3つのターゲットに分かれています。

- `CreateNewMDBase`: 共通のデータモデル（設定、Enum、Template）と `UserDefaults(JSON)` ストレージ管理。
- `CreateNewMD-App`: SwiftUI で作られたネイティブ macOS 設定アプリ（兼 メニューバーアプリ）。
- `CreateNewMD-CLI`: `swift-argument-parser` で構築されたファイル生成用のコア CLI。

## 要件 (Requirements)
- macOS 12 Monterey 以降 (Apple Silicon & Intel 両対応)
- Swift 5.9 以上 (開発時)

## LICENSE
MIT