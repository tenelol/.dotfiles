{ delib, modulesPath, ... }:
delib.host {
  name = "agent-main";
  type = "server";
  system = "x86_64-linux";
  features = [ "agent" ];
  nixos.imports = [ (modulesPath + "/virtualisation/incus-virtual-machine.nix") ];
}
