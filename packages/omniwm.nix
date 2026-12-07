{
  lib,
  stdenvNoCC,
  fetchurl,
  libarchive,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "omniwm";
  version = "0.9.0";

  src = fetchurl {
    url = "https://github.com/OmniNull/OmniWM/releases/download/v${finalAttrs.version}/OmniWM-v${finalAttrs.version}.zip";
    hash = "sha256-yASw8mAXBvRs58Ue3xcy1Kjh4R0INDnNnsOZqyqCkVc=";
  };

  # unzip breaks the .app code signature; extract with bsdtar instead.
  dontUnpack = true;
  strictDeps = true;
  nativeBuildInputs = [ libarchive ];

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/Applications" "$out/bin"
    bsdtar -xf "$src" -C "$out/Applications"

    ln -s "$out/Applications/OmniWM.app/Contents/MacOS/OmniWM" "$out/bin/OmniWM"
    ln -s "$out/Applications/OmniWM.app/Contents/MacOS/omniwmctl" "$out/bin/omniwmctl"

    runHook postInstall
  '';

  meta = {
    description = "macOS tiling window manager inspired by Niri and Hyprland";
    homepage = "https://github.com/OmniNull/OmniWM";
    changelog = "https://github.com/OmniNull/OmniWM/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl2Only;
    mainProgram = "OmniWM";
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
