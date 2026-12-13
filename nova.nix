{ buildGoModule, fetchFromGitHub }:

let
  rev = "065aef566a55f64ad210848813f24ce4d5b2ffd4";
  version = "1.0.10";
in
buildGoModule {
  pname = "nova";
  inherit version;

  src = fetchFromGitHub {
    owner = "ch55secake";
    repo = "nova";
    inherit rev;
    hash = "sha256-+rWa+hVYYJKzMjsdg+rAQCKfIsrATzndGnKQP6UGnDI=";
  };
  vendorHash = "sha256-Z65Db6LyBBD0KF/7tO0HY3G68yxjIJKFlwsptNj06hg=";

  # The CLI embeds both workers at compile time.
  postConfigure = "make workers";
  subPackages = [ "cmd/nova" ];
  env.CGO_ENABLED = "0";
  ldflags = [
    "-s"
    "-w"
    "-X main.version=${version}"
  ];
}
