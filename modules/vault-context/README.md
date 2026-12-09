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

- project名はGit projectならoriginのrepository名（先頭の `.` は除く。このdotfilesは `dotfiles`）、非Git projectはユーザーが決める。
- notesの記録の種類は `## 決定`・`## 理由`・`## 手順`・`## リスク`・`## 未決` の5つの見出しで表す。`rg '^## 未決' ~/projects/dev-context` で全projectを横断できる。
- ホスト間の共有は `tenelol/dev-context` へのpush・pullで行う。各ホストの作業ツリーはそのホストの全セッションで共有するため、pullは `--autostash` 付きで行い、commitは自分のprojectのパスに限る（手順はprotocol）。各ホストで `dev-context-init <project root>` を実行すると、clone/pull、`core.hooksPath` と `rebase.autoStash` の設定、projectフォルダの作成、入口リンクとexcludeの設定を行う。
- `tenelol-life` の個人プロフィールは対象外で、同repositoryの `profile/README.md` に従う。

## 2. 管理元と配布先

構成は `denix` モジュールで定義し、システム構成に統合されたHome Managerで配布する。Pi向けの配布は `macbook` だけ、それ以外はデスクトップ（`macbook`・`nvidia-desktop`）とagent VM（`agent-main`・`agent-sub`）が対象。反映は `nh` でswitchする。

| 管理元 | 配布先・役割 |
| --- | --- |
| `modules/vault-context/files/shared/global-rules.md` | 共通ルール。各エージェント固有部と結合して `~/.codex/AGENTS.md`・`~/.claude/CLAUDE.md`・`~/.gemini/config/AGENTS.md` |
| `modules/pi-coding-agent/files/AGENTS.md` | `~/.pi/agent/AGENTS.md`（`modules/pi-coding-agent` が配布） |
| `modules/vault-context/files/codex/dev-context-protocol.md` | `~/.codex/dev-context-protocol.md` と `~/.pi/agent/dev-context-protocol.md`（後者は `modules/pi-coding-agent` が配布） |
| `modules/vault-context/files/dev-context-init.py` | `~/.local/bin/dev-context-init` の実装。テストは `tests/test_dev_context_init.py` で、コマンドのビルド時に実行される |
| `.agents/skills/dev-context-init/SKILL.md` | `~/.agents/skills/dev-context-init/` と、そこへの `~/.claude/skills/`・`~/.gemini/config/skills/` のリンク（`modules/codex-skills` が配布） |
| `modules/vault-context/default.nix` | それ以外の配布と、pre-pushフック用のgitleaks |

配布先のファイルを直接編集せず、管理元を変更する。`vault-context` というモジュール名は旧Obsidian Vault連携の名残。

## 3. 旧構造

旧project context（各repositoryの `.git/project-context/`、非Gitの `context.old-v4/`、backup repository `tenelol/<project名>-context`）とObsidian Vault連携（`tenelol/vault-context` とその検索インデックス）は、dev-contextへ移したうえで削除した。消したものは macbook の `~/archive/2026-12-08-context-cleanup.tar.zst` にまとめてある。Obsidianの使用もやめ、Vault本体（`~/obsidian`）とアプリは同日に削除した。GitHubの `tenelol/obsidian` も削除した。Vault（Git履歴を含む）とアプリ設定は `~/archive/2026-12-08-obsidian.tar.zst` にある。

## 4. 他の人・端末へ引き継ぐ場合

ルールとツールはdotfilesから、記録は `tenelol/dev-context` から取得できる。`~/sensitive-materials/` はどちらにも含まれないため、必要なら別に移す。このdotfilesの配布処理は所有者の環境向けで、第三者がそのまま適用する汎用インストーラーではない。
