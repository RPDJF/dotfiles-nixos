{ pkgs ? import <nixpkgs> { } }:

let
  version = "1.0.0-nightly.20261226.145";

  src = pkgs.fetchFromGitHub {
    owner = "ViceVerse-cz";
    repo = "Serein";
    rev = "v1.0.0-nightly.20261226.145";
    hash = "sha256-WZyj67qAaJF+l7mmeEv3fxMLT16vLiGs77CAah9Wpgs=";
  };

  serein = pkgs.callPackage "${src}/packaging/nix/package.nix" { };
in
serein.overrideAttrs (_: {
  pname = "serein-discord";
  inherit src;
  inherit version;
})
