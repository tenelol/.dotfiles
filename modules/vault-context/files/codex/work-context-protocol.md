# Work context protocol

業務repositoryで、記録の保存・初期化・docsへの移動が必要なときだけ読む。現在のrepository・docs・issue・PR・CI・runtimeで完結する作業では読まない。

## 対象と置き場所

- 対象は業務repository: originのownerが本人（GitHubの`tenelol`）以外のprivate repository。`gh repo view --json owner,visibility`で判定し、originがGitHub以外で判定できなければユーザーに確認する。非Git projectはユーザーが業務用と指定したものだけ。それ以外では使わず、メモは`docs/`へ書く。
- 保存先はprivate repository `tenelol/work-context` の1つだけ。各ホストでは`~/projects/work-context`にcloneし、案件ごとのフォルダ`<案件名>/`に分ける。案件名はGit projectならoriginのrepository名、非Git projectはユーザーが決める。
- 案件repositoryの入口はproject rootの`context`シンボリックリンク（`~/projects/work-context/<案件名>/`を指す。Gitのローカルexcludeに`/context`）。
- 入口がない、または旧正本を指しているときは、ユーザーに確認せず`work-context-init <project root>`を実行する。work-contextのclone/pull、案件フォルダの作成、リンクとexclude、`core.hooksPath`の設定を行う。案件名を導けなければ`--name`を付ける。旧正本は消さない。

## 案件フォルダ

```text
<案件名>/
├── sources/   人間が書いたもの・受け取ったものの原文
└── notes/     AIが書いたもの
```

- `sources/`: ユーザーの発言の原文、案件先から受け取った資料。言い換え・補足・誤字修正をしない。出典・発言者・記録日はfrontmatterに書き、本文と分ける。抜粋は連続した範囲をそのまま残す。訂正は上書きせず別ファイルにする。Webページや公式ドキュメントなどURLで取り直せるものは保存せず、notesにURLを書く。
- `notes/`: AIの抽出・要約・分析・判断・手順。平らに置く。ファイル名は話題が分かる名前にし、タイトルは本文のH1にする。frontmatterは次の3つだけにする。

  ```yaml
  ---
  summary: 一行要約
  sources:
    - ../sources/<file>
  created: YYYY-MM-DD
  ---
  ```

  記録の種類は見出しで表し、`## 決定`・`## 理由`・`## 手順`・`## リスク`・`## 未決`の5つだけを必要なものに使う（`rg '^## 未決' ~/projects/work-context`で全案件を横断できるようにするため）。検証・承認してもsourcesへ移さない。
- 契約書・個人情報・顧客データなどの重要資料はwork-contextに入れず、gitの外の`~/work-private/<案件名>/`に置く。notesからは`~/work-private/<案件名>/<file>`で参照する。
- secret・認証情報・会話全文・システムprompt・raw tool output・routine logは保存しない。

## 読み方

1. 作業開始時に`git -C ~/projects/work-context pull --rebase -q`で他ホストの記録を取り込む。失敗したら原因を報告し、ローカルの記録で続ける。
2. `rg -n '^summary:' ~/projects/work-context/<案件名>/notes`で一覧を見て、関係するnoteだけ開く。noteは`sources`の原文と現在の一次情報で確認し、noteだけを一次情報として扱わない。
3. 足りないときだけ`sources/`を`rg`で検索する。

## 保存

再構成しにくく今後の判断に効く情報だけを、既存noteとの重複を確認して保存・更新する。repositoryから容易に再構成できる情報は残さない。プロジェクトをまたぐ本人の価値判断・選好は`~/projects/tenelol-life/profile/README.md`に従って保存し、noteにはこの案件での適用理由だけを残す。

保存したら次を行う。

1. `git -C ~/projects/work-context add <案件名> && git -C ~/projects/work-context commit -m '<案件名>: <内容>'`
2. `git -C ~/projects/work-context pull --rebase`。衝突したら`git rebase --abort`で戻して報告する。
3. `git -C ~/projects/work-context push`。pre-pushフックがgitleaksでsecretを検査する。検出されたらpushせず、該当箇所を直して報告する。

## docsへの移動

確定したnoteは、ユーザーの承認を得て案件repositoryの`docs/`等へ移し、移したnoteは消す。案件repository本体のcommit・pushはユーザーが行う。

## 旧構造

旧正本（Git common-dirの`project-context/`、非Git projectの`context.old-v4/`）と旧backup repository（`tenelol/<案件名>-context`）は2026-12-08にwork-contextへ移行済みで、読み取りだけにする。旧Obsidian Vault（`~/obsidian`。macbookだけ）は過去情報が必要なときだけ`rg`で直接検索する。
