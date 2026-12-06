{
  delib,
  hm,
  lib,
  pkgs,
  ...
}:
let
  platform =
    {
      aarch64-darwin = "darwin_arm64";
      x86_64-darwin = "darwin_amd64";
      aarch64-linux = "linux_arm64";
      x86_64-linux = "linux_amd64";
    }
    .${pkgs.stdenv.hostPlatform.system} or null;
in
delib.module {
  name = "antigravity-cli";

  options = delib.singleEnableOption (platform != null);

  nixos.ifEnabled.programs.nix-ld.enable = true;

  home.ifEnabled.home.activation.bootstrapAgy = hm.dag.entryAfter [ "writeBoundary" ] ''
    $DRY_RUN_CMD ${lib.getExe pkgs.python3} ${./files/bootstrap.py} \
      ${lib.getExe pkgs.curl} ${lib.escapeShellArg platform} "$HOME/.local/bin/agy" \
      || echo "warning: agy bootstrap failed. Home Manager will retry on the next activation." >&2
  '';
}
