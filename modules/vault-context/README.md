# work context 引き継ぎ資料

確認日: 2026-12-08

対象: このdotfilesで管理するCodex・Claude Code・Pi・Antigravity共通の作業記録（work context）。パスの `~` は利用者のホームディレクトリを表す。

全体の運用ルールはdotfilesで管理し、業務repository（originのownerが本人（GitHubの`tenelol`）以外のprivate repository）の公開前の下書きだけを、private repository `tenelol/work-context` に案件ごとに置く。個人repositoryではwork contextを使わず、メモを `docs/` に書いてcommit・pushする。運用ルールの正本は[work context protocol](files/codex/work-context-protocol.md)で、本書は構造の説明である。

## 1. 構成

```text
~/projects/work-context/          tenelol/work-context のclone（各ホスト）
├── README.md
├── .githooks/pre-push            pushのたびにgitleaksでsecretを検査する
└── <案件名>/
    ├── sources/                  人間が書いたもの・受け取ったものの原文
    └── notes/                    AIが書いたもの（平ら。frontmatterは summary・sources・created）

<案件repository>/context -> ~/projects/work-context/<案件名>/   入口（Gitのローカルexcludeに /context）
~/work-private/<案件名>/          gitの外に置く重要資料（契約書・個人情報・顧客データなど）
```

- 案件名はGit projectならoriginのrepository名、非Git projectはユーザーが決める。旧project contextから移した案件は、旧backup repository名から `-context` を除いた名前。
- notesの記録の種類は `## 決定`・`## 理由`・`## 手順`・`## リスク`・`## 未決` の5つの見出しで表す。`rg '^## 未決' ~/projects/work-context` で全案件を横断できる。
- ホスト間の共有は `tenelol/work-context` へのpush・pullで行う。各ホストで `work-context-init <project root>` を実行すると、clone/pull、`core.hooksPath` の設定、案件フォルダの作成、入口リンクとexcludeの設定を行う。

## 2. 管理元と配布先

構成は `denix` モジュールで定義し、システム構成に統合されたHome Managerで配布する。Pi向けの配布は `macbook` だけ、それ以外はデスクトップ（`macbook`・`nvidia-desktop`）とagent VM（`agent-main`・`agent-sub`）が対象。反映は `nh` でswitchする。

| 管理元 | 配布先・役割 |
| --- | --- |
| `modules/vault-context/files/shared/global-rules.md` | 共通ルール。各エージェント固有部と結合して `~/.codex/AGENTS.md`・`~/.claude/CLAUDE.md`・`~/.gemini/config/AGENTS.md` |
| `modules/pi-coding-agent/files/AGENTS.md` | `~/.pi/agent/AGENTS.md` |
| `modules/vault-context/files/codex/work-context-protocol.md` | `~/.codex/work-context-protocol.md` と `~/.pi/agent/work-context-protocol.md` |
| `modules/vault-context/files/work-context-init.py` | `~/.local/bin/work-context-init` の実装。テストは `tests/test_work_context_init.py` で、コマンドのビルド時に実行される |
| `.agents/skills/work-context-init/SKILL.md` | `~/.agents/skills/work-context-init/`（`modules/codex-skills` が配布） |
| `modules/vault-context/default.nix` | 上記の配布と、pre-pushフック用のgitleaks |

配布先のファイルを直接編集せず、管理元を変更する。`vault-context` というモジュール名は旧Obsidian Vault連携の名残で、旧Vault用のMCP・CLIは削除済み。

## 3. 旧project context（v4）からの移行

2026-12-08に、10案件（tokiwa、executive-club、2026-ict-summer-ict-e-source、tokyo-opendata、iniad_moocs_ios、Play-Motion、form-sales-system、yadori、overseassales-dev、kia）の正本をwork-contextへ移した。

- `canonical/user/` と `canonical/sources/internal/` は `sources/` へ、`ai_output/<分類>/` は `notes/` へ移した。`INDEX.md`・`status`・`status_note`・`promoted_to` は廃止し、`status_note` は本文末尾に残した。
- 旧正本（Git common-dirの `project-context/`、非Git projectの `context.old-v4/`）と旧backup repository（`tenelol/<案件名>-context`）は削除もarchiveもしていない。読み取りだけにし、問題がなければ所有者が片付ける。
- 旧正本でgitから除外していた重要資料は `~/work-private/<案件名>/` へコピーした（macbookだけ）。
- 他のホストでは、業務repositoryで `work-context-init` を実行すると、旧正本を指すリンクが新しい場所へ張り替わる。

## 4. 他の人・端末へ引き継ぐ場合

ルールとツールはdotfilesから、記録は `tenelol/work-context` から取得できる。`~/work-private/` はどちらにも含まれないため、必要なら別に移す。このdotfilesの配布処理は所有者の環境向けで、第三者がそのまま適用する汎用インストーラーではない。
