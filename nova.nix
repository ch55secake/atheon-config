{ buildGoModule, fetchFromGitHub }:

let
  rev = "7cb3550d5c97b5b28f1ae3d15bd963c0f5eee490";
  version = "1.0.4";
in
buildGoModule {
  pname = "nova";
  inherit version;

  src = fetchFromGitHub {
    owner = "ch55secake";
    repo = "nova";
    inherit rev;
    hash = "sha256-CKtFAOj1D0nOVY8U18xI1cJZk+Gb2GnIHAKL9T8FmZU=";
  };
  vendorHash = "sha256-jbqR91anHE7ts3w1hKgz3FmZfJAoK2z+0/hrMazN66U=";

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
