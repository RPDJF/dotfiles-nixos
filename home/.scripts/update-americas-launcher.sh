#!/usr/bin/env bash
set -euo pipefail

OWNER="isaac-btw"
REPO="AmericasLauncher-linux"
TARGET_FILE="/etc/nixos/custom-apps/app-americas-launcher.nix"
API_URL="https://api.github.com/repos/${OWNER}/${REPO}/releases/latest"

for cmd in curl jq nix nix-prefetch-url diff mktemp; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Missing required command: $cmd" >&2
    exit 1
  fi
done

if [ ! -f "$TARGET_FILE" ]; then
  echo "Target file does not exist: $TARGET_FILE" >&2
  exit 1
fi

release_json="$(curl -fsSL -H "Accept: application/vnd.github+json" "$API_URL")"

tag_name="$(printf '%s' "$release_json" | jq -r '.tag_name // empty')"
version="${tag_name#v}"

asset_url="$(printf '%s' "$release_json" | jq -r '
  .assets[]
  | select(.name | test("AppImage$"))
  | .browser_download_url
' | head -n 1)"

if [ -z "$version" ] || [ -z "$asset_url" ]; then
  echo "Could not resolve latest tag or AppImage asset from $API_URL" >&2
  exit 1
fi

raw_hash="$(nix-prefetch-url --type sha256 "$asset_url")"
sri_hash="$(nix hash convert --hash-algo sha256 --to sri "$raw_hash")"

backup_file="${TARGET_FILE}.$(date +%Y%m%d%H%M%S).bak"
cp -p "$TARGET_FILE" "$backup_file"

tmp_file="$(mktemp)"
trap 'rm -f "$tmp_file"' EXIT

cat > "$tmp_file" <<EOF
{ pkgs ? import <nixpkgs> { }, lib ? pkgs.lib }:

let
  pname = "americas-launcher";
  version = "${version}";

  src = pkgs.fetchurl {
    url = "${asset_url}";
    hash = "${sri_hash}";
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
      mkdir -p \$out/share/applications \$out/share/icons/hicolor/256x256/apps \$out/share/pixmaps

      desktop_src="\$(find "\${contents}" -maxdepth 2 -name '*.desktop' | head -n 1 || true)"
      if [ -n "\$desktop_src" ]; then
        install -m 444 "\$desktop_src" "\$out/share/applications/\${pname}.desktop"
        substituteInPlace "\$out/share/applications/\${pname}.desktop" \\
          --replace-warn 'Exec=AppRun' "Exec=\${pname}" \\
          --replace-warn 'Exec=AmericasLauncher' "Exec=\${pname}" || true
      fi

      icon_src="\$(find "\${contents}" -maxdepth 4 \( -name '*americas*.png' -o -name '*.png' -o -name '*.svg' \) | head -n 1 || true)"
      if [ -n "\$icon_src" ]; then
        case "\$icon_src" in
          *.svg)
            install -m 444 "\$icon_src" "\$out/share/icons/hicolor/scalable/apps/\${pname}.svg"
            ;;
          *)
            install -m 444 "\$icon_src" "\$out/share/icons/hicolor/256x256/apps/\${pname}.png"
            install -m 444 "\$icon_src" "\$out/share/pixmaps/\${pname}.png"
            ;;
        esac
      fi
    '';

  meta = {
    description = "Americas Launcher Linux AppImage wrapped for Nix";
    homepage = "https://github.com/${OWNER}/${REPO}";
    license = lib.licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
    mainProgram = pname;
  };
}
EOF

install -m 0644 "$tmp_file" "$TARGET_FILE"

echo "Backup saved to: $backup_file"
echo "Updated to version: $version"
echo ""
diff -u "$backup_file" "$TARGET_FILE" || true