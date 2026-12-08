# dev context 引き継ぎ資料

確認日: 2026-12-08

対象: このdotfilesで管理するCodex・Claude Code・Pi・Antigravity共通の開発記録（dev context）。パスの `~` は利用者のホームディレクトリを表す。

全体の運用ルールはdotfilesで管理し、projectごとの記録は個人開発・業務案件を問わずprivate repository `tenelol/dev-context` にまとめる。projectの `docs/` には、他の人や別のマシンに必要な内容を必要なときに整えて写す。運用ルールの正本は[dev context protocol](files/codex/dev-context-protocol.md)で、本書は構造の説明である。

## 1. 構成

```text
~/projects/dev-context/            tenelol/dev-context のclone（各ホスト）
├── README.md
├── .githooks/pre-push             pushのたびにgitleaksでsecretを検査する
└── <project名>/
    ├── sources/                   人間が書いたもの・受け取った資料の原文
    └── notes/                     AIが書いたもの（平ら。frontmatterは summary・sources・created）

<project>/context -> ~/projects/dev-context/<project名>/   入口（Gitのローカルexcludeに /context）
~/sensitive-materials/<project名>/  gitの外に置く機微な資料（個人情報・契約条件や金額・認証情報・顧客の実データを含むもの）
```

- project名はGit projectならoriginのrepository名（先頭の `.` は除く。このdotfilesは `dotfiles`）、非Git projectはユーザーが決める。旧project contextから移したprojectは、旧backup repository名から `-context` を除いた名前。
- notesの記録の種類は `## 決定`・`## 理由`・`## 手順`・`## リスク`・`## 未決` の5つの見出しで表す。`rg '^## 未決' ~/projects/dev-context` で全projectを横断できる。
- ホスト間の共有は `tenelol/dev-context` へのpush・pullで行う。各ホストで `dev-context-init <project root>` を実行すると、clone/pull、`core.hooksPath` の設定、projectフォルダの作成、入口リンクとexcludeの設定を行う。
- `tenelol-life` の個人プロフィールは対象外で、同repositoryの `profile/README.md` に従う。

## 2. 管理元と配布先

構成は `denix` モジュールで定義し、システム構成に統合されたHome Managerで配布する。Pi向けの配布は `macbook` だけ、それ以外はデスクトップ（`macbook`・`nvidia-desktop`）とagent VM（`agent-main`・`agent-sub`）が対象。反映は `nh` でswitchする。

| 管理元 | 配布先・役割 |
| --- | --- |
| `modules/vault-context/files/shared/global-rules.md` | 共通ルール。各エージェント固有部と結合して `~/.codex/AGENTS.md`・`~/.claude/CLAUDE.md`・`~/.gemini/config/AGENTS.md` |
| `modules/pi-coding-agent/files/AGENTS.md` | `~/.pi/agent/AGENTS.md` |
| `modules/vault-context/files/codex/dev-context-protocol.md` | `~/.codex/dev-context-protocol.md` と `~/.pi/agent/dev-context-protocol.md` |
| `modules/vault-context/files/dev-context-init.py` | `~/.local/bin/dev-context-init` の実装。テストは `tests/test_dev_context_init.py` で、コマンドのビルド時に実行される |
| `.agents/skills/dev-context-init/SKILL.md` | `~/.agents/skills/dev-context-init/`（`modules/codex-skills` が配布） |
| `modules/vault-context/default.nix` | 上記の配布と、pre-pushフック用のgitleaks |

配布先のファイルを直接編集せず、管理元を変更する。`vault-context` というモジュール名は旧Obsidian Vault連携の名残で、旧Vault用のMCP・CLIは削除済み。

## 3. 旧project contextからの移行

2026-12-08に、業務10件（tokiwa、executive-club、2026-ict-summer-ict-e-source、tokyo-opendata、iniad_moocs_ios、Play-Motion、form-sales-system、yadori、overseassales-dev、kia）と個人4件（dotfiles、portfolio、clapboard、sukikiji）の正本をdev-contextへ移した。同日に `tenelol/work-context` から `tenelol/dev-context` へ改名し、`~/work-private` は `~/sensitive-materials` へ改名した。

- `canonical/user/` と `canonical/sources/internal/` は `sources/` へ、`ai_output/<分類>/` は `notes/` へ移した（v3のHTMLはMarkdownへ変換）。`INDEX.md`・`status`・`status_note`・`promoted_to` は廃止し、`status_note` は本文末尾に残した。
- 旧正本でgitから除外していた資料のうち、仕様書・設計書・QA表などは `sources/` に入れ、担当者の連絡先・身分証の画像・提案や見積もりの資料などは `~/sensitive-materials/<project名>/` に残した（macbookだけ）。
- 旧正本（Git common-dirの `project-context/`、非Git projectの `context.old-v4/`）と旧backup repository（`tenelol/<project名>-context`）は削除もarchiveもしていない。読み取りだけにし、問題がなければ所有者が片付ける。
- 他のホストでは、projectで `dev-context-init` を実行すると、旧正本や改名前の場所を指すリンクが新しい場所へ張り替わる。

## 4. 他の人・端末へ引き継ぐ場合

ルールとツールはdotfilesから、記録は `tenelol/dev-context` から取得できる。`~/sensitive-materials/` はどちらにも含まれないため、必要なら別に移す。このdotfilesの配布処理は所有者の環境向けで、第三者がそのまま適用する汎用インストーラーではない。
