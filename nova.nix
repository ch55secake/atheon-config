{ buildGoModule, fetchFromGitHub }:

let
  rev = "e9b8cda538501a1bdbcdef978298b84d05c04608";
in
buildGoModule {
  pname = "nova";
  version = "unstable-2026-12-12";

  src = fetchFromGitHub {
    owner = "ch55secake";
    repo = "nova";
    inherit rev;
    hash = "sha256-E9/Ch4nMix0OsFx5Nut07+fKGhcJ4Y09QfrNacm1KRc=";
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
