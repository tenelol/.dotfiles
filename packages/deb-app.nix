{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  cairo,
  cups,
  dbus,
  expat,
  gdk-pixbuf,
  glib,
  gtk3,
  libdrm,
  libgbm,
  libGL,
  libcap_ng,
  libnotify,
  libpulseaudio,
  libseccomp,
  libsecret,
  libusb1,
  libuuid,
  libxkbcommon,
  nspr,
  nss,
  openssl,
  pango,
  pipewire,
  systemd,
  tpm2-tss,
  vulkan-loader,
  xdg-utils,
  xorg,
  zlib,
}:
# An Electron app from a vendor apt repository, as listed in
# modules/linux-apps/files/apps.json. The .deb keeps the app in
# /usr/lib/<libDir>; autoPatchelf points its binaries at the store.
app:
stdenv.mkDerivation {
  pname = app.name;
  inherit (app) version;

  src = fetchurl {
    url = "${app.repository}/${app.filename}";
    inherit (app) sha256;
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  buildInputs = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    cairo
    cups
    dbus
    expat
    gdk-pixbuf
    glib
    gtk3
    libdrm
    libgbm
    libcap_ng
    libnotify
    libseccomp
    libsecret
    libusb1
    libuuid
    libxkbcommon
    nspr
    nss
    openssl
    pango
    pipewire
    (lib.getLib systemd)
    tpm2-tss
    zlib
    stdenv.cc.cc
  ]
  ++ (with xorg; [
    libX11
    libXcomposite
    libXdamage
    libXext
    libXfixes
    libXrandr
    libXtst
    libxcb
    libxshmfence
  ]);

  # Chromium opens these by name at run time.
  runtimeDependencies = [
    (lib.getLib systemd)
    libGL
    libpulseaudio
    pipewire
    vulkan-loader
  ];

  # Qt shims are only used under a Qt desktop theme, which this setup lacks.
  autoPatchelfIgnoreMissingDeps = [
    "libQt5Core.so.5"
    "libQt5Gui.so.5"
    "libQt5Widgets.so.5"
    "libQt6Core.so.6"
    "libQt6Gui.so.6"
    "libQt6Widgets.so.6"
  ];

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb --fsys-tarfile "$src" | tar -x --no-same-owner
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib"
    cp -r "usr/lib/${app.libDir}" "$out/lib/"
    cp -r usr/share "$out/share"
    rm -rf "$out/share/doc" "$out/share/lintian"
    runHook postInstall
  '';

  # Unpacking and patching take minutes here, while a remote builder would
  # fetch the .deb and send back gigabytes of unpacked app.
  preferLocalBuild = true;

  # One wrapper instead of wrapGAppsHook's per-binary ones, so the helper
  # processes Chromium starts stay unwrapped.
  dontWrapGApps = true;

  postFixup = ''
    makeWrapper "$out/lib/${app.libDir}/${app.executable}" "$out/bin/${app.bin}" \
      "''${gappsWrapperArgs[@]}" \
      --prefix PATH : ${lib.makeBinPath [ xdg-utils ]} \
      ${
        lib.concatStrings (
          lib.mapAttrsToList (name: value: "--set-default ${name} ${value} ") (app.wrapperEnv or { })
        )
      }\
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}"
  '';

  meta = {
    inherit (app) description;
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = app.bin;
  };
}
