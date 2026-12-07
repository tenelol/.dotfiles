{ delib, ... }:
delib.host {
  name = "macbook";
  type = "laptop";
  system = "aarch64-darwin";
  features = [ "fullDesktop" ];

  rice = "rift";

  myconfig = {
    codex-notion-token.enable = false;
  };
}
