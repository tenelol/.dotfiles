# Kanata と VirtualHIDDevice driver

macOS のキー変換は Kanata に一本化し、出力に使う Karabiner の VirtualHIDDevice driver だけを単体で入れる。Karabiner-Elements 本体は入れない。

## 構成

- Kanata の公式バイナリ: [`packages/kanata-with-cmd.nix`](../packages/kanata-with-cmd.nix)。
- 署名付きの driver 単体 pkg と、互換性のための版固定: [`modules/darwin-installers/default.nix`](../modules/darwin-installers/default.nix)。既存の同版 driver は再インストールせず引き継ぐ。
- driver の常駐 daemon と、Karabiner-Elements 本体からの移行: [`modules/kanata/default.nix`](../modules/kanata/default.nix)。本体の SMAppService 登録を解除し、driver の自動起動を denix の `launchd.daemons.kanata-vhid` へ移す。ユーザーの Karabiner 設定は消さない。
- 単体 driver の構成と起動手順は [Kanata の macOS setup](https://github.com/jtroo/kanata/blob/v1.12.0/docs/setup-macos.md) と [driver の公式手順](https://github.com/pqrs-org/Karabiner-DriverKit-VirtualHIDDevice/tree/v6.14.0#usage) に従う。

## 制約

- Kanata と driver の protocol の版を合わせる。Kanata 1.12.0 は Karabiner-Elements 16.3.0 に同梱の daemon 8.5.0 に接続できず、物理キーボードの入力も手放した。
- Karabiner-Elements 本体を入れない。本体の Core Service も物理キーボードを取り合い、英数キーなどが二重に入力される。`launchctl disable` しても、本体の起動に伴ってサービスが再登録された。
- 公式の `uninstall.sh` は driver も消すので使わない。driver 自体の削除・deactivate はしない。

## 版を上げるとき

- Kanata の release note で、上げる先の driver protocol に対応したかを確かめてから、Kanata と driver の組み合わせを決める。main branch の文書に書かれただけでは、安定版が出たと判断しない。本体のインストールで解決しようとしない。
- 入っている driver の版は `pkgutil --pkg-info org.pqrs.Karabiner-DriverKit-VirtualHIDDevice` で確かめる。
- 上げたあと、Caps と f/v のレイヤーが動くことを実機で確かめる。

## Linux(nvidia-desktop)の構成

Mac の Cmd と Ctrl を、アプリから区別できる形で再現する。設定は [`modules/kanata/files/linux-mac.kbd`](../modules/kanata/files/linux-mac.kbd) と [`modules/kanata/default.nix`](../modules/kanata/default.nix)。macOS 側の `kanata.kbd` / `common.kbd` とは別のファイル。

- 切り替え: [kanata-switcher](https://github.com/7mind/kanata-switcher) が niri の wlr-foreign-toplevel-management からフォーカス中の app_id を受け取り、kanata の TCP サーバー(`127.0.0.1:10000`)に `ChangeLayer` を送る。app_id が `com.mitchellh.ghostty` で始まるもの(quake terminal を含む)は `native`、それ以外は `base` にする。
- `base`(既定): Cmd を押すと Ctrl と `cmd` レイヤー、Caps 長押しで Ctrl と `macctl` レイヤー、Option で Alt と `opt` レイヤーが効く。
- `native`(Ghostty): Cmd は Super のまま、Caps 長押しはただの Ctrl。Ghostty の共通 config の `super+` バインドが効き、Ctrl+C は SIGINT になる。`native` に書いていないキーは `delegate-to-first-layer` で `base` の動作を引き継ぐので、`base` は最初に定義したレイヤーのままにする。
- `cmd`: ←/→ を Home/End、↑/↓ を Ctrl+Home/End にする。`macctl`: a/e/b/f/p/n/h/d を macOS の Control の移動と削除にする。`opt`: ←/→/Backspace を Ctrl 付きの単語単位の操作にする。どれも外すのは対応する修飾キーだけで、Shift は残す。
- レイヤー名に `mctl` は使わない。F3 に割り当てた Mission Control のキー名と同じになる。
- TCP サーバーは nixpkgs のモジュールの `port` で起動する。`extraArgs` で `--port` を渡すと、モジュールが `PrivateNetwork` などでネットワークを塞ぐのでつながらない。kanata はポート番号だけ渡すと 127.0.0.1 で待ち受け、モジュールも systemd の IP フィルターで localhost だけを通す。
- Option を `opt` レイヤーに取られるので、niri の Ctrl+Alt+Shift+←/→ は使えない(Alt+Shift+H/L を使う)。
- 確かめ方: `echo '{"RequestCurrentLayerName":{}}' | nc 127.0.0.1 10000` で今のレイヤーを、`journalctl --user -u kanata-switcher` で切り替えのログを見る。
