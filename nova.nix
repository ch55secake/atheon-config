{ buildGoModule, fetchFromGitHub }:

let
  rev = "5c6fdac72b2e613a075bd055cbe24868082112bf";
in
buildGoModule {
  pname = "nova";
  version = "unstable-2026-12-12";

  src = fetchFromGitHub {
    owner = "ch55secake";
    repo = "nova";
    inherit rev;
    hash = "sha256-1FPs26zm2spD0MH1WWWjXUFYNg5XlNxrIrtJBbtn+LQ=";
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
