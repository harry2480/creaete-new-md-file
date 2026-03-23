# グローバル・ショートカットの設定手順（案B）

Finderの現在のウィンドウ（最前面のウィンドウ）やデスクトップを自動認識してファイルを作成する CLI のアップデートが完了しました。

この機能（`--front-finder` オプション）を使えば、**どのアプリを開いていても、あるいはFinder上で好きなタイミングで好きなショートカットキー（例: `Cmd + Shift + M` 等）を押すだけで**瞬時にファイルが作成できます。

以下の手順で、キーボードショートカットを登録してください。

## 1. グローバル・クイックアクションの作成

1. Mac で **Automator.app** を開きます（`Cmd + Space` 👉 `Automator`）
2. 「新規書類」から **「クイックアクション」 (Quick Action)** を選んで「選択」します。
3. 画面上部の設定を以下に変更します。
   - ワークフローが受け取る現在の項目： **「入力なし」 (no input)**
   - 検索対象： **「すべてのアプリケーション」 (any application)**
4. 左側の検索バーで **「AppleScriptを実行」 (Run AppleScript)** を検索し、右側の領域にドラッグ＆ドロップします。

## 2. スクリプトの記述

追加した「AppleScript を実行」の中に、以下のコードを貼り付けます。

```applescript
on run {input, parameters}
    -- CLI に --front-finder オプションを付けて実行するだけです
    set cliPath to "/Users/ryota/Desktop/dev/Create-New-Markdown-File/create-md"
    
    -- ここに実行コマンドを書きます
    set cmd to cliPath & " --front-finder"
    
    try
        do shell script cmd
    on error errMsg
        display alert "ファイル作成エラー" message errMsg
    end try
    
    return input
end run
```

## 3. 保存してショートカットキーを割り当てる

1. 自動化スクリプトを保存します。上部メニューの **ファイル > 保存 (`Cmd + S`)** を選び、名前を「`新規Markdown作成`」等にして保存します。
2. その後、Macの **システム設定 (System Settings)** アプリを開きます。
3. **キーボード** -> **キーボードショートカット...** をクリックします。
4. 左側のリストから **「サービス」 (Services)** または **「アプリケーションで開く」等の項目（OSバージョンによって名称が異なります）** を選び、**「一般」 (General)** カテゴリの中に、先ほど保存した「`新規Markdown作成`」があるか探します。
5. 「`新規Markdown作成`」の右側にある「なし」という文字をクリックし、お好きなショートカット（例: `Cmd + Shift + N` や `Option + Cmd + M` など、他と被りにくいもの）を実際に入力します。
6. 「完了」を押して閉じます。

---

**🔥 これで設定完了です！** 
Finder で適当なフォルダを開いた状態で、先ほど設定したショートカットキーを押してみてください。最前面のフォルダに、設定アプリで指定した通りの内容でファイルがサクッと生成され、エディタで自動的に開くはずです。
