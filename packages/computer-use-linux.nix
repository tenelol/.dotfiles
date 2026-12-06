{
  fetchurl,
  stdenv,
  autoPatchelfHook,
}:
stdenv.mkDerivation rec {
  pname = "computer-use-linux";
  version = "0.7.64";
  src = fetchurl {
    url = "https://github.com/agent-sh/computer-use-linux/releases/download/v${version}/computer-use-linux-x86_64-unknown-linux-gnu";
    hash = "sha256-JoqQlW+CB8/qsX9ZSxA4TJU9TC9dwBDQfoDY7nocqL4=";
  };
  dontUnpack = true;
  nativeBuildInputs = [ autoPatchelfHook ];
  installPhase = "install -Dm755 $src $out/bin/computer-use-linux";
}
