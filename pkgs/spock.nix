{ stdenvNoCC, fetchurl }:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "spock";
  version = "0.13.0";

  src = fetchurl {
    url = "https://github.com/leostera/spock/releases/download/v${finalAttrs.version}/spock-aarch64-apple-darwin.tar.gz";
    sha256 = "f3f295a930289638637a91cd6870f14bbe94c718957e8858905cc8a118b4f147";
  };

  sourceRoot = ".";
  installPhase = ''
    install -Dm755 spock $out/bin/spock
  '';

  meta.platforms = [ "aarch64-darwin" ];
})
