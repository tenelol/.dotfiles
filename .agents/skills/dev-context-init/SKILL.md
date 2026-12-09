---
name: dev-context-init
description: projectで作業を始めるときに、project rootの`context`リンクがない、またはリンク先が存在しない場合に使う。dev-contextのclone/pullと入口の張り替えを行う。
---

# Dev Context Init

projectの入口`context`を、`~/projects/dev-context/<project名>/`へのリンクにする。対象と保存の規則は`~/.codex/dev-context-protocol.md`に従う。

```sh
dev-context-init "/absolute/project/root"
```

- dev-contextがなければ`tenelol/dev-context`をcloneし、あれば`pull --rebase --autostash`する。作業ツリーは同じホストの全セッションで共有しているため、他のセッションの未commitの変更があってもpullが止まらないよう`rebase.autoStash`を`true`にする。`core.hooksPath`を`.githooks`にし、pushのたびにgitleaksが動くようにする。
- project名は、既存のリンク先、Git projectのoriginのrepository名（先頭の`.`は除く）の順に決める。非Git projectで導けなければ、ユーザーに確認した名前を`--name`で渡す。
- projectフォルダの`sources/`と`notes/`を作り、`context`リンクとGitのローカルexclude（`/context`）を設定する。
- 既存のリンクは張り替えるだけで、リンク先は消さない。
- 終了コード1で止まったら、削除・上書き・abort・`git stash drop`で通さず、出力をそのまま報告する。
- 終わったら、出力されたリンク先と`git -C ~/projects/dev-context status -sb`を確認する。
