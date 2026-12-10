# agent VMのブラウザー

agent VM（Linux、`agent-chrome` サービスのChromeをchrome-devtools MCPで操作するホスト）でINIAD関連サイト（`*.iniad.org`、MOOCsに埋め込まれたINIADアカウントのGoogle資料）を開くときは、Chromeの `iniad` プロファイルを使う。`Default` プロファイルでは開かない。

## 開き方

起動中のChromeに `--profile-directory=iniad` で窓を開かせる。プロファイルがなければこのとき作成される。開いたタブは同じCDP（127.0.0.1:9222）に出るので、`list_pages` で選んで操作する。

```bash
DISPLAY=:99 google-chrome-stable --user-data-dir="$HOME/.config/agent-chrome" --profile-directory=iniad '<URL>'
```

## ログイン

- MOOCsのサインインで `accounts.iniad.org` のフォームが出たら、ユーザーにRexのpaneで認証情報を貼ってもらう。`rex split -b "$REX_BLOCK" --split=below --wait -- node scripts/iniad-login.mjs` を起動すると、非表示入力した値をCDPで直接フォームへ入れて送信する。認証情報をチャット・ログ・ファイルへ出さない。
- Google資料が「Google アカウントにログイン」と出たら、同じタブで `https://accounts.google.com/ServiceLogin?continue=https%3A%2F%2Fdocs.google.com%2F` を開き、`<username>@iniad.org` を入力する。INIAD SSO経由で通り、本人確認画面の「続行」で完了する。`continue` にMOOCsのURLを渡すとGoogleが400を返す。
- ログイン後にMOOCsページを開き直し、埋め込みスライドが表示されることをスクリーンショットで確認する。
- もう一方のVMでログイン済みなら、`agent-cookie-sync` でiniadプロファイルのcookieを移せる。INIADのSSOはそのまま通るが、Googleは "Signed out" になる。その場合はアカウント選択画面で `<username>@iniad.org` を選ぶと、SSOで再サインインできる。
