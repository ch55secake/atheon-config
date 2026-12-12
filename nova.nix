{ buildGoModule, fetchFromGitHub }:

let
  rev = "fbc725b0d2233845bcdc74e531a875e6b41d57b9";
in
buildGoModule {
  pname = "nova";
  version = "unstable-2026-12-12";

  src = fetchFromGitHub {
    owner = "ch55secake";
    repo = "nova";
    inherit rev;
    hash = "sha256-DN3MsD9qzt9H+66DYDFclrbPon2Wt3sRWYN2MRVKS2Q=";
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
