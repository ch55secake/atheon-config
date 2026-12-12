{ buildGoModule, fetchFromGitHub }:

let
  rev = "9e872246625637ec26a0469b38894c47ad32e07e";
in
buildGoModule {
  pname = "nova";
  version = "unstable-2026-12-12";

  src = fetchFromGitHub {
    owner = "ch55secake";
    repo = "nova";
    inherit rev;
    hash = "sha256-enkpxQYBHvdl18Bcrb3rdq2fAWzQUgP8KhwQcnZrBik=";
  };
  vendorHash = "sha256-jbqR91anHE7ts3w1hKgz3FmZfJAoK2z+0/hrMazN66U=";

  # The CLI embeds both workers at compile time.
  postConfigure = "make workers";
  subPackages = [ "cmd/nova" ];
  env.CGO_ENABLED = "0";
  ldflags = [
    "-s"
    "-w"
    "-X main.version=${builtins.substring 0 7 rev}"
  ];
}
