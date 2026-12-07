# macOS の window manager（Rift・OmniWM）

rice ごとに window manager を選ぶ（README の Rice 節）。各 window manager のモジュールは、選ばれていないとき `darwin.ifDisabled` の `preActivation` で自分の launchd agent を bootout し、残ったプロセスを止める（`modules/desktop/default.nix` の `stopDarwinWindowManager`）。他の window manager の名前は持たないので、同時には動かない。

## Rift

- 三本指の workspace 切替のため、公式配布の 0.6.4 を使う（[`packages/rift.nix`](../packages/rift.nix)）。0.6.3 以降は scroll の action が無いと通常の workspace の action へフォールバックするので、独自パッチもソースからの再ビルドも要らない。0.5.8 系では scrolling layout の gesture が scrolling 用の handler にしか渡らず、scrolling の gesture を無効にすると通常の三本指切替も効かなかった。
- 設定は [`modules/rift/files/config.toml`](../modules/rift/files/config.toml)。`settings.layout.scrolling.gestures` は無効、`settings.gestures` は有効にする。
- 版を上げるときは、scrolling layout の上で、ウィンドウの上と空の workspace の両方から三本指で切り替えられるかを実機で確かめる。

## OmniWM

### 設定の管理

- 0.9.0 から設定は Luau になり、部分指定が効く（[`modules/omniwm/default.nix`](../modules/omniwm/default.nix)）。[`modules/omniwm/files/settings.luau`](../modules/omniwm/files/settings.luau) を毎 switch で `~/.config/omniwm/settings.luau` へ通常ファイルとして配置する。GUI で変えた値は次の switch で戻るので、残したい変更はこのファイルへ移す。
- `hotkeys` は省略したグローバル操作が `Unassigned` になる（`undo`/`redo` とパレット・Overview のローカル操作を除く）ため、使うバインドを全部書く。未知のキーや廃止されたホットキー ID があるとファイル全体が拒否されて既定へ戻る。
- 壁紙から枠線を塗り直す `borders-theme.luau`（[wallpaper-theming.md](./wallpaper-theming.md)）と、ディスプレイ UUID に結びつく `monitors`・`routing` を置く `local.luau` は `settings.luau` から `require("./...")` で読み、無いときだけ初期ファイルをシードして switch をまたいで保つ。

### 配置と版の更新

- 画面収録の権限と Raycast からの発見のため、Nix store への symlink ではなく `/Applications/OmniWM.app` に通常配置する（`modules/darwin-installers/files/apps.json`、中身は [`packages/omniwm.nix`](../packages/omniwm.nix)）。Home Manager 側にはアプリを入れず、launchd agent だけを `/Applications` の実行ファイルへ向ける。
- 版は [`packages/omniwm.nix`](../packages/omniwm.nix) で公式リリース zip とハッシュを固定する。darwin-installers は起動中のアプリを上書きしないので、switch の前に OmniWM を正常終了する。正常終了では launchd が再起動しないため、switch 後に `launchctl kickstart gui/$(id -u)/org.nix-community.home.omniwm` で起動する。

### バーと枠線

- OmniWM の rice では SketchyBar と JankyBorders を無効にし、内蔵の workspace bar と枠線を使う（`rices/darwin/omniwm.nix`）。
- バーは OmniShell のスタイルが描き、スタイルの値が `workspaceBar` より優先される。スタイル（profile）は `~/.config/omniwm/shell/<名前>/shell.luau` のフォルダで、そこに無いウィジェットは内蔵のものが使われる。
- バーは自作の profile `tener`（[`modules/omniwm/files/shell/tener/`](../modules/omniwm/files/shell/tener/)）で描き、ノッチの段を埋める高さで常に出す。値と理由は `shell.luau` のコメントにある。配色は profile が `matugen` テーマを指す（[wallpaper-theming.md](./wallpaper-theming.md)）。アイランドは `island` を既定の無効のままにして出さない。
- ウィジェットは3つとも profile 自前の Luau で、内蔵のものは並べていない。表示内容は各 `init.luau` の先頭のコメントにある。
  - `nix-menu`（左端）: NixOS のロゴ。クリックで `open-menu-anywhere` を実行し、前面アプリのメニューを Apple メニューごと出す。メニューバーはバーの裏に隠れて押せないので、その代わりになる。内蔵の `apple-menu`・`app-menu` は2つに分かれるので使わない。
  - `spaces`（左）: ワークスペースの番号だけを出す。内蔵の `workspaces` も `indicator = "numbers"`・`compact = true` で番号だけになるが、フォーカス中の番号を幅2倍の pill にしてばねで動かすため自作している。
  - `status`（右）: 時刻と、必要なときだけ出る曲・Wi-Fi・バッテリー。内蔵の時計はホバーで枠が出るので使わず、時刻のクリックで内蔵のカレンダーだけを借りて開く。
- バーの背景はバー自身の不透明な塗り（`workspaceBar` の `transparentBackground = false`・`backgroundOpacity = 1`・`barFill = "background"`）で、全幅の画面端まで塗られる。以前はウィジェットが幅 8000pt の帯を敷いていたが、その後ろに並べたウィジェットが画面外へ押し出されるのでやめた。Liquid Glass（`material = "glass"`）は、すぐ裏に出ているメニューバーの文字が透けるので使わない。
- profile の選択は GUI が書く `~/.config/omniwm/shell/shell.luau` に入り、dotfiles では管理しない。新しいマシンでは一度だけ `omniwmctl shell profile tener` を実行する。既製のスタイルへ戻すには `omniwmctl shell profile vitreus`。
- フォーカス枠はウィンドウの角丸に沿って描かれ、枠の角を変える設定は無い。ウィンドウの角を macOS の `NSConvolutionOverride1`・`NSConvolutionOverride2`（0 は無視されるので 0.01）で四角くすれば角の隙間は埋まるが、見た目の好みで採っていない。
- OmniWM の rice では macOS のメニューバーを自動で隠さない。隠していると、ポインタを画面の最上端に当ててメニューバーが出た瞬間に Phi が前面に出て、OmniWM がそのワークスペースへ切り替えた。OmniWM のマウス追従（`followsMouse`）を切っても起きたので、OmniWM 側の設定では防げない。メニューバーはバーの裏に隠れ、ノッチのある画面ではウィンドウの領域も変わらない。
  - OmniWM は全幅のバーがメニューバーの段（`overlappingMenuBar`）にあると、起動時とバー設定の切り替え時にメニューバーの自動非表示をオンにする（上流 `MenuBarAutohideHold.swift`）。これを止める設定は GUI にも `settings.luau` にも無い。
  - OmniWM が書くのはその切り替えの時だけなので、外から戻せば保たれる。launchd agent `omniwm-menu-bar`（[`keep-menu-bar-visible.sh`](../modules/omniwm/files/keep-menu-bar-visible.sh)）が `.GlobalPreferences.plist` の変更を監視し、`_HIHideMenuBar` が true なら System Events で自動非表示をオフにする。初回は macOS がオートメーション（System Events の操作）の許可を求める。システム設定で自動非表示をオンにしても、この agent がすぐに戻す。
  - switch でも `modules/omniwm/default.nix` が `_HIHideMenuBar` を false で書くが、反映は次のログインまで待つので、すぐ効くのは agent の方。
- 配色は [wallpaper-theming.md](./wallpaper-theming.md)。
- Rift 固有のレイアウトや任意コマンドの起動は、別のキーボード daemon で真似しない。
