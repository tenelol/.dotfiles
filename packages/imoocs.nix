{
  pkgs,
  lib,
  # Forces a keyring backend, e.g. a file keyring on hosts without a Secret Service.
  keyringBackend ? null,
}:
let
  pythonWithKeyring = pkgs.python3.withPackages (pythonPackages: [
    pythonPackages.browser-cookie3
    pythonPackages.keyring
    # Provides the file keyrings that `keyringBackend` can select.
    pythonPackages.keyrings-alt
  ]);
in

pkgs.stdenvNoCC.mkDerivation {
  pname = "imoocs";
  version = "0.3.11";

  src = ./imoocs/imoocs;
  dontUnpack = true;

  nativeBuildInputs = [
    pkgs.makeWrapper
  ];

  installPhase = ''
    runHook preInstall

    install -Dm755 "$src" "$out/bin/imoocs"
    wrapProgram "$out/bin/imoocs" \
      --prefix PATH : ${
        lib.makeBinPath [
          pkgs.coreutils
          pkgs.findutils
          pythonWithKeyring
          pkgs.qpdf
          pkgs.resvg
          (pkgs.callPackage ./imoocs/svg2pdf.nix { })
          (pkgs.tesseract.override {
            enableLanguages = [
              "eng"
              "jpn"
            ];
          })
        ]
      }${
        lib.optionalString (keyringBackend != null) " --set-default PYTHON_KEYRING_BACKEND ${keyringBackend}"
      }

    runHook postInstall
  '';

  meta = {
    description = "Agent-safe wrapper for INIAD MOOCs operations";
    homepage = "https://moocs.iniad.org";
    license = lib.licenses.mit;
    mainProgram = "imoocs";
    platforms = lib.platforms.unix;
  };
}
