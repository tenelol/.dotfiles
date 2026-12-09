{
  lib,
  fetchFromGitHub,
  rustPlatform,
  makeWrapper,
  grim,
  wtype,
}:
rustPlatform.buildRustPackage rec {
  pname = "computer-use-linux";
  version = "0.7.67";

  src = fetchFromGitHub {
    owner = "agent-sh";
    repo = "computer-use-linux";
    tag = "v${version}";
    hash = "sha256-ZPXx/E2QStodthHG4XH97GxaGkJ3oLwV4UB7EEYsSoQ=";
  };

  cargoHash = "sha256-stJzlP6PHqiVsNEmiqhWkM6OSA09Q1nTPLShhGvPmnQ=";

  # Tests require a live session bus, AT-SPI, and Wayland compositor.
  doCheck = false;

  nativeBuildInputs = [ makeWrapper ];

  postInstall = ''
    mkdir -p "$out/share/computer-use-linux"
    cp -r skills/computer-use-linux "$out/share/computer-use-linux/skill"

    wrapProgram "$out/bin/computer-use-linux" \
      --suffix PATH : "${
        lib.makeBinPath [
          grim
          wtype
        ]
      }"
  '';

  meta = {
    description = "Linux desktop automation CLI and MCP server for AI agents";
    homepage = "https://github.com/agent-sh/computer-use-linux";
    mainProgram = "computer-use-linux";
    platforms = lib.platforms.linux;
  };
}
