{ buildGoModule, fetchFromGitHub }:

let
  rev = "276d4d7901f6e6d7337ff73ceb18d7fc5d9cd1dc";
  version = "1.0.17-dev.276d4d7";
in
buildGoModule {
  pname = "nova";
  inherit version;

  src = fetchFromGitHub {
    owner = "ch55secake";
    repo = "nova";
    inherit rev;
    hash = "sha256-+f/NZ5ss4Uz89mOX6tyqIq/nET3NC1cPhdwvo55BQxI=";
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
