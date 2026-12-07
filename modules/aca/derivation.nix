{
  stdenv,
  fetchurl,
  autoPatchelfHook,
  openssl,
}:

# Azure Container Apps CLI. Release and hash as in scoretech-mono's
# .github/scripts/install-aca.sh.
stdenv.mkDerivation rec {
  pname = "aca";
  version = "1.0.0-preview.5";

  src = fetchurl {
    url = "https://github.com/microsoft/azure-container-apps/releases/download/aca-cli-v${version}/aca-cli-v${version}-linux-x64.tar.gz";
    sha256 = "9c2619f5dc3cb33b99a81e60284614d2ec1016eafb132a803f5678860407355a";
  };

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [
    openssl
    stdenv.cc.cc.lib
  ];

  unpackPhase = "tar -xzf $src";

  installPhase = ''
    install -Dm755 aca $out/bin/aca
  '';

  meta.platforms = [ "x86_64-linux" ];
}
