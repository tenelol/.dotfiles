# Linux agent desktop

`nvidia-desktop`（niri）で AI エージェントからデスクトップと Zen・Chrome を操作するための構成メモ。定義は [modules/computer-use-linux](../modules/computer-use-linux/default.nix)、[modules/zen-browser](../modules/zen-browser/default.nix)、[modules/agent-browser](../modules/agent-browser/default.nix)、[modules/codex-skills](../modules/codex-skills/default.nix) にある。

## 初回の手順

`nh os switch . -H nvidia-desktop` の反映後に、以下を1回実行する。

1. 再ログインする（`uinput` グループ追加と `at-spi2-core` によるアクセシビリティ設定をセッションへ反映するため）。
2. MCP サーバーを登録する:
   ```fish
   claude mcp add --scope user computer-use-linux -- computer-use-linux mcp
   codex mcp add computer-use-linux -- computer-use-linux mcp
   ```
3. 動作診断を通す:
   ```fish
   computer-use-linux doctor | jq .readiness
   agent-browser doctor --offline
   ```

## 制約

- **niri は seat が一つ**: `computer-use-linux` がポインターとフォーカスを直接動かすため、エージェントの GUI 操作中は人間が同時にデスクトップを操作できない。
- **混在スケールではウィンドウ bounds が返らない**: `nvidia-desktop` は 4K 1.5 倍と FHD 1.0 倍のモニターが混在しており（[nvidia-desktop.kdl](../modules/niri/files/nvidia-desktop.kdl)）、ウィンドウの bounds が取得できないため全画面の座標で操作する。
- **`uinput` グループの意味**: niri には RemoteDesktop portal がないため、絶対座標クリックは `/dev/uinput` 経由で行う。ユーザーを `uinput` グループに入れることで、そのユーザー権限の全プロセスが仮想入力デバイスを作って任意のキーボード・ポインター入力を注入できるようになる。
- **Zen の Marionette は必要なときだけ有効にする**: Marionette 付きの Zen は全ページで `navigator.webdriver` が `true` になり bot 判定を受けやすいので、`zen-agent start` で Zen を再起動して有効にし、作業後に `zen-agent stop` で戻す。どちらもセッションを復元する。
- **`agent-browser doctor --fix` と `agent-browser install` は使わない**: どちらも上流の Chrome for Testing をダウンロードして入れ直すが、NixOS では動かない。Chrome は `pkgs.google-chrome` を使い、`~/.agent-browser/config.json` の `executablePath` で固定している。

## 版の更新方法

- **`computer-use-linux`**: [packages/computer-use-linux.nix](../packages/computer-use-linux.nix) の `version`・`src.hash`・`cargoHash` を上流の新しいタグに合わせて更新し、単体ビルドと `nh os build . -H nvidia-desktop` で確認する。同梱スキル（`$out/share/computer-use-linux/skill`）もバイナリと同じ版へ自動で追従する。
- **`agent-browser`・`google-chrome`**: `nix flake update nixpkgs` で nixpkgs の pin を進める。同梱スキル（`${pkgs.agent-browser}/skills/agent-browser`）も自動で追従する。固定 nixpkgs の `agent-browser` は binary cache にない場合、LTO を含むローカルビルドが走る。
