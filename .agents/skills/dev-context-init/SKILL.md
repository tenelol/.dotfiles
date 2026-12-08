---
name: dev-context-init
description: projectで作業を始めるときに、project rootの`context`リンクがない、または旧project context・改名前の`~/projects/work-context`を指している場合に使う。dev-contextのclone/pullと入口の張り替えを行う。
---

# Dev Context Init

projectの入口`context`を、`~/projects/dev-context/<project名>/`へのリンクにする。対象と保存の規則は`~/.codex/dev-context-protocol.md`に従う。

```sh
dev-context-init "/absolute/project/root"
```

- dev-contextがなければ`tenelol/dev-context`をcloneし、あれば`pull --rebase`する。`core.hooksPath`を`.githooks`にし、pushのたびにgitleaksが動くようにする。
- project名は、既存のリンク先、旧backup repository（`<project名>-context`）、Git projectのoriginのrepository名（先頭の`.`は除く）の順に決める。非Git projectで導けなければ、ユーザーに確認した名前を`--name`で渡す。
- projectフォルダの`sources/`と`notes/`を作り、`context`リンクとGitのローカルexclude（`/context`）を設定する。
- 旧正本は消さない。Git projectの`<common-dir>/project-context/`はそのまま残し、リンクだけ張り替える。非Git projectの`context/`は`context.old-v4/`へ名前を変えて残す。
- 停止したら（想定外の`context`ディレクトリ、`context.old-v4/`の衝突、clone・pullの失敗）、削除・上書きで通さず原因を報告する。
- 終わったら、出力されたリンク先と`git -C ~/projects/dev-context status -sb`を確認する。
