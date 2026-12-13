{ buildGoModule, fetchFromGitHub }:

let
  rev = "fdda187f139e1a8addd4743e8c27e1d0e06f9851";
  version = "1.0.17";
in
buildGoModule {
  pname = "nova";
  inherit version;

  src = fetchFromGitHub {
    owner = "ch55secake";
    repo = "nova";
    inherit rev;
    hash = "sha256-0EYrvV5hTpVRZxPFvVPZAgHmGiv/gtM90CQEBz72chA=";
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
