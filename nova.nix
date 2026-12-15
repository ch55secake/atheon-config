{ buildGoModule, fetchFromGitHub }:

let
  rev = "6148caffd67d07674a1ac807fe6f4470e4c32306";
  version = "1.0.18-dev.6148caf";
in
buildGoModule {
  pname = "nova";
  inherit version;

  src = fetchFromGitHub {
    owner = "ch55secake";
    repo = "nova";
    inherit rev;
    hash = "sha256-VKSNKYWTzTnQhCoAlzUTL+e9a89vAgjG1ptdDquNglk=";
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
