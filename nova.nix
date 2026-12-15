{ buildGoModule, fetchFromGitHub }:

let
  rev = "ae6ecc175099b3b5a0019821b27d192613f545e5";
  version = "1.0.18-dev.ae6ecc1";
in
buildGoModule {
  pname = "nova";
  inherit version;

  src = fetchFromGitHub {
    owner = "ch55secake";
    repo = "nova";
    inherit rev;
    hash = "sha256-Y30kUflYoUsfALMPJ0A7VxiVPVqc75s1ozokh4BYDUU=";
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
