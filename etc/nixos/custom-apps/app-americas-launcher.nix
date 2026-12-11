{ pkgs ? import <nixpkgs> { }, lib ? pkgs.lib }:

let
  pname = "americas-launcher";
  version = "0.1.5";

  src = pkgs.fetchurl {
    url = "https://github.com/isaac-btw/AmericasLauncher-linux/releases/download/v0.1.5/AmericasLauncher-v0.1.5-linux-x64.AppImage";
    hash = "sha256-jVS7wY2XDwGvzi1S0Gbmi9qeEpYQ8CftGbtJtxTfiAM=";
  };
in
pkgs.appimageTools.wrapType2 {
  inherit pname version src;

  extraPkgs = p: with p; [
    icu
    fontconfig
    freetype
    libGL
    libX11
    libXcursor
    libXi
    libXrandr
    libSM
    libICE
  ];

  extraInstallCommands =
    let
      contents = pkgs.appimageTools.extract { inherit pname version src; };
    in
    ''
      mkdir -p $out/share/applications $out/share/icons/hicolor/256x256/apps $out/share/pixmaps

      desktop_src="$(find "${contents}" -maxdepth 2 -name '*.desktop' | head -n 1 || true)"
      if [ -n "$desktop_src" ]; then
        install -m 444 "$desktop_src" "$out/share/applications/${pname}.desktop"
        substituteInPlace "$out/share/applications/${pname}.desktop" \
          --replace-warn 'Exec=AppRun' "Exec=${pname}" \
          --replace-warn 'Exec=AmericasLauncher' "Exec=${pname}" || true
      fi

      icon_src="$(find "${contents}" -maxdepth 4 \( -name '*americas*.png' -o -name '*.png' -o -name '*.svg' \) | head -n 1 || true)"
      if [ -n "$icon_src" ]; then
        case "$icon_src" in
          *.svg)
            install -m 444 "$icon_src" "$out/share/icons/hicolor/scalable/apps/${pname}.svg"
            ;;
          *)
            install -m 444 "$icon_src" "$out/share/icons/hicolor/256x256/apps/${pname}.png"
            install -m 444 "$icon_src" "$out/share/pixmaps/${pname}.png"
            ;;
        esac
      fi
    '';

  meta = {
    description = "Americas Launcher Linux AppImage wrapped for Nix";
    homepage = "https://github.com/isaac-btw/AmericasLauncher-linux";
    license = lib.licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
    mainProgram = pname;
  };
}
