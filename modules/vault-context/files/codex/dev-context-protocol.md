# Dev context protocol

projectの記録の保存・初期化・docsへの移動が必要なとき、またはdev-contextのpullが衝突したときだけ読む。現在のrepository・docs・issue・PR・CI・runtimeで完結する作業では読まない。

## 対象と置き場所

- 対象は、個人開発・業務案件を問わず作業するGit repositoryと、ユーザーがprojectとして指定した非Gitのフォルダ。`tenelol-life`（`profile/` の規則に従う）と `dev-context` 自身は対象外。
- 保存先はprivate repository `tenelol/dev-context` の1つだけ。各ホストでは`~/projects/dev-context`にcloneし、projectごとのフォルダ`<project名>/`に分ける。project名はGit projectならoriginのrepository名（先頭の`.`は除く）、非Git projectはユーザーが決める。
- projectの入口はproject rootの`context`シンボリックリンク（`~/projects/dev-context/<project名>/`を指す。Gitのローカルexcludeに`/context`）。
- 入口がない、またはリンク先が存在しないときは、ユーザーに確認せず`dev-context-init <project root>`を実行する。dev-contextのclone/pull、projectフォルダの作成、リンクとexclude、`core.hooksPath`と`rebase.autoStash`の設定を行う。project名を導けなければ`--name`を付ける。

## projectフォルダ

```text
<project名>/
├── sources/   人間が書いたもの・受け取った資料の原文
└── notes/     AIが書いたもの
```

- `sources/`: ユーザーの発言の原文と、案件先などから受け取った資料（仕様書・設計書・QA表など）。言い換え・補足・誤字修正をしない。出典・発言者・記録日はfrontmatterに書き、本文と分ける。抜粋は連続した範囲をそのまま残す。訂正は上書きせず別ファイルにする。Webページや公式ドキュメントなどURLで取り直せるものは保存せず、notesにURLを書く。
- `notes/`: AIの抽出・要約・分析・判断・手順。平らに置く。ファイル名は話題が分かる名前にし、タイトルは本文のH1にする。frontmatterは次の3つだけにする。

  ```yaml
  ---
  summary: 一行要約
  sources:
    - ../sources/<file>
  created: YYYY-MM-DD
  ---
  ```

  記録の種類は見出しで表し、`## 決定`・`## 理由`・`## 手順`・`## リスク`・`## 未決`の5つだけを必要なものに使う（`rg '^## 未決' ~/projects/dev-context`で全projectを横断できるようにするため）。検証・承認してもsourcesへ移さない。
- 個人情報（担当者の連絡先、身分証などの画像を含む）・契約条件や金額・認証情報・顧客の実データを含む資料はdev-contextに入れず、gitの外の`~/sensitive-materials/<project名>/`に置く。notesからは`~/sensitive-materials/<project名>/<file>`で参照する。gitleaksはPDFやOfficeファイルの中身を検査しないため、資料を入れる前に中身を確認する。
- dev-contextには、secret・認証情報・会話全文・システムprompt・raw tool output・routine logを保存しない。

## 読み方

1. 作業開始時に`git -C ~/projects/dev-context pull --rebase --autostash -q`で他ホストの記録を取り込む。作業ツリーは同じホストの全セッションで共有しているため、他のセッションの未commitの変更があっても止まらないよう`--autostash`を付ける。衝突したときは「保存」の手順3と失敗時の規則に従う。それ以外の失敗（オフライン・認証など）は原因を報告し、ローカルの記録で続ける。
2. `rg -n '^summary:' ~/projects/dev-context/<project名>/notes`で一覧を見て、関係するnoteだけ開く。noteは`sources`の原文と現在の一次情報で確認し、noteだけを一次情報として扱わない。
3. 足りないときだけ`sources/`を`rg`で検索する。

## 保存

再構成しにくく今後の判断に効く情報だけを、既存noteとの重複を確認して保存・更新する。repositoryから容易に再構成できる情報は残さない。プロジェクトをまたぐ本人の価値判断・選好は`~/projects/tenelol-life/profile/README.md`に従って保存し、noteにはこのprojectでの適用理由だけを残す。

保存したら次を行う。

1. `git -C ~/projects/dev-context status`で、ブランチ上にいて、`rebase in progress`も`Unmerged paths`もないことを確かめる。そうでなければ`add`も`commit`もせず、失敗時の規則に従う。
2. `git -C ~/projects/dev-context add -- <project名> && git -C ~/projects/dev-context commit -m '<project名>: <内容>' -- <project名>`。他のセッションがaddした別projectの変更を混ぜないよう、addもcommitも自分の`<project名>`に限る。
3. `git -C ~/projects/dev-context pull --rebase --autostash -q`。rebaseで衝突したら`git -C ~/projects/dev-context rebase --abort`で戻して報告する。autostashの適用が衝突しても終了コードは0なので、pushと`&&`でつながず、`git -C ~/projects/dev-context diff --name-only --diff-filter=U`が空であることを確かめてから次へ進む。
4. `git -C ~/projects/dev-context push`。pre-pushフックがgitleaksでsecretを検査する。検出されたらpushせず、該当箇所を直して報告する。

失敗したときは次のとおりにする。

- 保存やpullの前からrebaseの途中や未解決の衝突があれば、他のセッションのものなので、abortも解決もせずに止めて報告する。戻すのは自分のpullで起きたrebaseの衝突だけにする。
- pushがnon-fast-forwardで拒否されたら、手順3の`pull --rebase --autostash`をしてから1回だけpushし直す。それでも失敗したら報告する。
- autostashを戻すときに衝突したら（`Applying autostash resulted in conflicts`）、解決のために変更を捨てたり`git stash drop`・`git checkout`・`git reset`をしたりせず、そのまま止めて報告する。他のセッションの変更はstashに残っている。

## docsへの写し

記録の正本はdev-contextに置き、projectの`docs/`には、他の人や別のマシンに必要な内容を必要になったときに整えて写す。写した内容の正本は`docs/`になり、元のnoteは消すか`docs/`へのリンクだけにする。

- 個人repository（originのownerが本人（GitHubの`tenelol`））の`docs/`は、検証したうえでcommit・pushしてよい。
- それ以外のrepositoryでは、ユーザーの承認を得て`docs/`等へ写す。commit・pushはユーザーが行う。
