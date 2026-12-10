{ pkgs ? import <nixpkgs> { } }:

let
  version = "1.0.0-nightly.20261208.122";

  src = pkgs.fetchFromGitHub {
    owner = "ViceVerse-cz";
    repo = "Serein";
    rev = "v1.0.0-nightly.20261208.122";
    hash = "sha256-UXoskMAvTuHQqqakUwX3VlB57fDqdjVMqdA5DtKz4RU=";
  };

  serein = pkgs.callPackage "${src}/packaging/nix/package.nix" { };
in
serein.overrideAttrs (_: {
  pname = "serein-discord";
  inherit src;
  inherit version;
})
