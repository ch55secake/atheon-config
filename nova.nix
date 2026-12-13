{ buildGoModule, fetchFromGitHub }:

let
  rev = "9c2eca468030701ec334902ef40b7bebf4c4e1ed";
  version = "1.0.18";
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
