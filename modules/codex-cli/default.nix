{
  delib,
  hostTraits,
  ...
}:
delib.module {
  name = "codex-cli";

  options = delib.singleEnableOption hostTraits.desktop;

  home.ifEnabled = {
    home.file.".codex/themes/tokyonight-muted.tmTheme" = {
      source = ./files/tokyonight-muted.tmTheme;
      force = true;
    };
    # The official installer keeps Codex self-updating outside Nix, so
    # completions come from whichever version is currently installed.
    xdg.configFile."fish/completions/codex.fish".text = ''
      command -q codex; and codex completion fish | source
    '';
  };
}
