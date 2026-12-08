---
name: work-context-init
description: 業務repositoryで作業を始めるときに、project rootの`context`リンクがない、または旧project context（v4以前）を指している場合に使う。work-contextのclone/pullと入口の張り替えを行う。
---

# Work Context Init

業務repository（originのownerが`tenelol`以外のprivate repository）の入口`context`を、`~/projects/work-context/<案件名>/`へのリンクにする。判定と保存の規則は`~/.codex/work-context-protocol.md`に従う。

```sh
work-context-init "/absolute/project/root"
```

- work-contextがなければ`tenelol/work-context`をcloneし、あれば`pull --rebase`する。`core.hooksPath`を`.githooks`にし、pushのたびにgitleaksが動くようにする。
- 案件名は、旧backup repository（`<案件名>-context`）があればその名前、なければGit projectのoriginのrepository名。非Git projectで導けなければ、ユーザーに確認した名前を`--name`で渡す。
- 案件フォルダの`sources/`と`notes/`を作り、`context`リンクとGitのローカルexclude（`/context`）を設定する。
- 旧正本は消さない。Git projectの`<common-dir>/project-context/`はそのまま残し、リンクだけ張り替える。非Git projectの`context/`は`context.old-v4/`へ名前を変えて残す。
- 停止したら（想定外の`context`ディレクトリ、`context.old-v4/`の衝突、clone・pullの失敗）、削除・上書きで通さず原因を報告する。
- 終わったら、出力されたリンク先と`git -C ~/projects/work-context status -sb`を確認する。
