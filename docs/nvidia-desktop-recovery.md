# nvidia-desktop に入れなくなったとき

nvidia-desktop への ssh、Rex、Sunshine は、普段は Tailscale を通る。Tailscale が落ちたときに、外から戻る手順を残す。

## LAN 経由の入り口

- tailnet 上に残る pve（192.168.40.237）を踏み台にして、LAN 側の sshd に入る。デスクトップは物理 NIC `enp3s0` でだけ 22 番を開けている（`modules/nixos-host-nvidia-desktop/default.nix`）。認証は鍵だけで、インターネットからはルーターが遮る。
- Mac の `~/.ssh/config` は手書きで管理している。次の項目があれば `ssh nvidia-desktop-lan` で入れる。

  ```
  Host nvidia-desktop-lan
    HostName nvidia-desktop.lan
    HostKeyAlias nvidia-desktop-lan
    User tener
    IdentityFile ~/.ssh/id_ed25519
    IdentitiesOnly yes
    ProxyJump pve
  ```

- `nvidia-desktop.lan` は pve 側で名前解決される。LAN の sshd は Tailscale SSH とホスト鍵が違うので、`HostKeyAlias` で known_hosts を分ける。

## 切り分け

- pve から `ping nvidia-desktop.lan` が通るのに ssh も入れないときは、カーネルは生きていて、ユーザー空間が固まっている。メモリを使い切ってスラッシングした可能性が高い。`journalctl -b -1` で `Under memory pressure` や tailscaled の watchdog を探す。
- ping も通らないときは、電源かカーネルが止まっている。実機で再起動するしかない。
- ssh で入れて Tailscale だけが止まっているなら、`sudo systemctl restart tailscaled` か `sudo tailscale up` で戻る。

## メモリを使い切らないための制限

- ビルドはすべてローカルで走る。`nixos-base` で、ビルドの並列数とコア数、nix-daemon のメモリを RAM の 40% までに制限している。上限を超えたビルドだけが失敗し、ホストは止まらない。
- nvidia-desktop では、これとは別に earlyoom が働く。`--avoid` で niri、sshd、tailscaled、VM（qemu）、Sunshine などを外している。
