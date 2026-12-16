{ buildGoModule, fetchFromGitHub }:

let
  rev = "651e438821a219e5879c280bd0876964159953f0";
  version = "1.0.18-dev.651e438";
in
buildGoModule {
  pname = "nova";
  inherit version;

  src = fetchFromGitHub {
    owner = "ch55secake";
    repo = "nova";
    inherit rev;
    hash = "sha256-qkjECFVkgyxKSHnbgPgdiutRHXHmJuMSTQpuQtuyo4w=";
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
