# herdr

herdr本体と `config.toml` は `modules/herdr/` で管理する。プラグインはNixの管理外で、
`herdr plugin install` が `~/.config/herdr/plugins/` に置く。新しいマシンでは手で入れ直す。

## Heeler

iPhone/iPadのHeelerアプリからherdrのエージェントを操作するためのプラグイン。
ペアリング用QRの表示、通知、Usageの取得を担う。macOSでは「リモートログイン」（SSH）を
オンにしておく必要がある。

```fish
herdr plugin install ZingerLittleBee/Heeler --ref plugin --yes
herdr plugin action invoke heeler.pair
```

`heeler.pair` はherdrのポップアップにPairing CodeのQRを出す。アプリで読み取ると、
アプリの公開鍵が制限付きの行として `~/.ssh/authorized_keys` に追記される。
