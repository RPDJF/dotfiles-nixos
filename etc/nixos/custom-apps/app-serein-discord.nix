{ pkgs ? import <nixpkgs> { } }:

let
  version = "1.0.0-nightly.20261231.152";

  src = pkgs.fetchFromGitHub {
    owner = "ViceVerse-cz";
    repo = "Serein";
    rev = "v1.0.0-nightly.20261231.152";
    hash = "sha256-YDCapYnlZgNQ5ezMpHnKDf1++FARn0em4k5dN8Mt8O4=";
  };

  serein = pkgs.callPackage "${src}/packaging/nix/package.nix" { };
in
serein.overrideAttrs (_: {
  pname = "serein-discord";
  inherit src;
  inherit version;
})
