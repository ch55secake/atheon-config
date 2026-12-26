{ stdenvNoCC, fetchurl }:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "inforest";
  version = "0.1.7";

  src = fetchurl {
    url = "https://github.com/ch55secake/infinite-forest/releases/download/v${finalAttrs.version}/infinite-forest_${finalAttrs.version}_darwin_arm64.tar.gz";
    hash = "sha256-QX9+Y3k6oUTrCjI/25PKbK4gnxRWMdyVVtDWR0gFJJI=";
  };

  sourceRoot = ".";

  installPhase = ''
    install -Dm755 inforest $out/bin/inforest
  '';

  meta = {
    description = "Git worktrees for people and coding agents";
    homepage = "https://github.com/ch55secake/infinite-forest";
    mainProgram = "inforest";
    platforms = [ "aarch64-darwin" ];
  };
})
