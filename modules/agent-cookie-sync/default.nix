{
  delib,
  hostTraits,
  pkgs,
  ...
}:
delib.module {
  name = "agent-cookie-sync";

  # Any desktop that reaches both agent VMs over Tailscale SSH can run it.
  options = delib.singleEnableOption hostTraits.desktop;

  home.ifEnabled.home.packages = [
    (pkgs.writeShellScriptBin "agent-cookie-sync" ''
      exec ${pkgs.bash}/bin/bash ${./files}/agent-cookie-sync.sh "$@"
    '')
  ];
}
