{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchurl,
  fontconfig,
  libxkbcommon,
  linkFarm,
  mold,
  openssh,
  pkg-config,
  qt6,
  rustPlatform,
  sound-theme-freedesktop,
  wayland,
  zig_0_17,
}:
let
  version = "0.1.2-unstable-2026-12-04";

  # The fork's v0.1.2 tag is still its upstream, Little Arms; the rename to
  # Rex Community Client only exists on main, which has not been tagged since.
  src = fetchFromGitHub {
    owner = "goulinkh";
    repo = "rex-community";
    rev = "8da85947acece4b4e7e56c3b2064bb739fa0ca9a";
    hash = "sha256-Y+7Pys8WSu3jGO0lIT5A8Ie9IW7sywaWfk0kAFMawWE=";
  };

  libghostty-vt =
    let
      version = "1.0.2";
      release = name: hash: {
        inherit name;
        path = fetchurl {
          url = "https://release.files.ghostty.org/libghostty-vt/${version}/${name}";
          inherit hash;
        };
      };
    in
    stdenv.mkDerivation {
      pname = "libghostty-vt-rex-community";
      inherit version src;

      nativeBuildInputs = [ zig_0_17 ];

      # The client's own script checks these against the hashes it pins, adds
      # its patches and builds offline from the bundled Zig dependencies.
      env.LIBGHOSTTY_VT_SOURCES = linkFarm "libghostty-vt-sources" [
        (release "libghostty-vt-${version}.tar.gz" "sha256-Hcr6ijNX86a79PJpbmHeYRQAxUaVGHFnk9//018Aiz4=")
        (release "libghostty-vt-${version}-deps.tar.gz" "sha256-xWFW2+qC/fcfE78NcEzfQ5O2oEII1/lpHg1/YMf5yk0=")
      ];

      dontUseZigBuild = true;
      installPhase = ''
        runHook preInstall
        sh scripts/build-libghostty-vt.sh "$out"
        runHook postInstall
      '';
    };

  # qt-build-utils asks one qmake for every Qt module's headers and tools.
  qtEnv = qt6.env "qt6-rex-community" [
    qt6.qtdeclarative
    qt6.qtshadertools
    qt6.qtsvg
    qt6.qtwayland
  ];
in
rustPlatform.buildRustPackage {
  pname = "rex-community";
  inherit version src;

  cargoHash = "sha256-iOdREJNKwCfDobJJF7Ebjdm/OFSCD2edqXXmI1hj8tY=";

  cargoBuildFlags = [
    "-p"
    "rex-community"
  ];
  cargoTestFlags = [ "--workspace" ];

  # The Mac app's shortcuts, as kanata leaves Cmd as Super here, and no leader
  # on Ctrl+Space, which fcitx5 takes. The client does not read init.lua.
  # The second patch keeps Japanese on the baseline of the Latin text beside it.
  patches = [
    ./rex-community/mac-keys.patch
    ./rex-community/fallback-baseline.patch
  ];

  # NixOS has no /usr/share; the alert sounds would silently never play.
  postPatch = ''
    substituteInPlace app/cpp/notifier.cpp \
      --replace-fail '"/usr/share/sounds/' '"${sound-theme-freedesktop}/share/sounds/'
  '';

  env = {
    LIBGHOSTTY_VT_DIR = libghostty-vt;
    # GNU ld and gold, cxx-qt's pick here, stop at the order in which the static
    # libraries are passed.
    RUSTFLAGS = "-Clink-arg=-fuse-ld=mold";
  };

  # Set here because qtbase's setup hook points QMAKE at qtbase alone.
  preBuild = ''
    export QMAKE=${qtEnv}/bin/qmake
  '';

  nativeBuildInputs = [
    mold
    pkg-config
    qt6.wrapQtAppsHook
  ];

  # One test waits forever for a connection when ssh-add is missing.
  nativeCheckInputs = [ openssh ];

  buildInputs = [
    fontconfig
    libxkbcommon
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qtshadertools
    qt6.qtsvg
    qt6.qtwayland
    wayland
  ];

  postInstall = ''
    install -Dm644 packaging/rex-community.desktop -t "$out/share/applications"
    install -Dm644 packaging/icons/rex-community.png -t "$out/share/icons/hicolor/512x512/apps"
    for size in 16 24 32 48 64 128 256; do
      install -Dm644 "packaging/icons/rex-community-$size.png" \
        "$out/share/icons/hicolor/''${size}x$size/apps/rex-community.png"
    done

    licenses="$out/share/licenses/rex-community"
    install -Dm644 LICENSE LICENSES/*.txt -t "$licenses"
    cp -r ${libghostty-vt}/share/licenses/libghostty-vt "$licenses/"
  '';

  passthru = { inherit libghostty-vt; };

  meta = {
    description = "Unofficial Linux client for the Rex terminal multiplexer";
    homepage = "https://github.com/goulinkh/rex-community";
    license = lib.licenses.mit;
    mainProgram = "rex-community";
    platforms = lib.platforms.linux;
  };
}
