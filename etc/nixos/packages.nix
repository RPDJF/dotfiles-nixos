{ config, lib, pkgs, ... }:

let
  custom-app-blackshark-linux = pkgs.callPackage ./custom-apps/app-blackshark-linux.nix { };
in
# Service for custom-app-blackshark-linux
{
  systemd.user.services.blacksharkd = {
    wantedBy = [ "default.target" ];
    after = [ "graphical-session.target" ];

    serviceConfig = {
      ExecStart = "${custom-app-blackshark-linux}/bin/blacksharkd";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };

  services.gvfs.enable = true;

  nixpkgs.config.allowUnfree = true;
  programs.nix-ld.enable = true;

  # Enable Docker support
  virtualisation.docker.enable = true;
  systemd.services.docker.wantedBy = [ ];  # removes it from auto-start

  services.udev.packages = with pkgs; [
    custom-app-blackshark-linux
  ];
  environment.systemPackages = with pkgs; [
    pipewire.jack

    # Custom apps
    (callPackage ./custom-apps/app-serein-discord.nix { })
    #(callPackage ./custom-apps/app-hyprcapture.nix { })
    (callPackage ./custom-apps/app-bbport.nix { })
    custom-app-blackshark-linux
    #  Steam override
    (pkgs.writeShellScriptBin "steam-all-cpus" ''
      exec ${pkgs.util-linux}/bin/taskset -c "0-$(($(nproc) - 1))" \
        ${pkgs.steam}/bin/steam "$@"
    '')

    # Secure Boot utilities
    sbctl
  
    # Development tools
    kitty
    git                   # Version control
    vim                   # Classic editor
    vscode                # Visual Studio Code (GUI)
    fastfetch             # Compact system‑information summary
    openssl               # TLS/SSL library (for development and other tools that need it)
    bc                    # Arbitrary‑precision calculator (used in some scripts)
    btop
    unzip
    unrar
    mpv
    killall

    # System control utilities
    brightnessctl         # Laptop screen back‑light control
    pavucontrol           # Graphical mixer for PipeWire/PulseAudio
    nvtopPackages.nvidia  # NVIDIA GPU monitoring tool (like htop for GPUs)
    usbutils              # USB device utilities (lsusb, usb-devices, etc.)
  
    # Applications
    imv
    swappy
    aseprite
    whatsapp-electron
    librewolf
    ungoogled-chromium # for dev
    (discord.override {
      withVencord = true;
    })
    jellyfin-desktop
    proton-vpn
    (heroic.override {
    extraPkgs = pkgs': with pkgs'; [
      gamescope
      gamemode
      ];
    })
    (pkgs.wrapOBS {
      plugins = with pkgs.obs-studio-plugins; [
        wlrobs
        obs-backgroundremoval
        obs-pipewire-audio-capture
      ];
    })
    wireguard-tools
    opencode

    # System applications
    rofi
    clipse

    # -- Nautilus with smb
    nautilus
    cifs-utils

    # System utilities
    gnome-keyring
    libsecret
    python3
    libnotify # Notification library
    yt-dlp
    ffmpeg
    wlr-randr
    sound-theme-freedesktop
    appimage-run

    # native‑Wayland helpers
    pamixer               # Simple PulseAudio/pipewire‑pulse volume control
    playerctl             # MPRIS media‑player control (play/pause/next/prev)
    mako                  # Wayland‑native notification daemon
    networkmanager
    networkmanagerapplet  # Optional tray icon for NM
    wl-clipboard          # Wayland clipboard utilities (wl‑copy / wl‑paste)
    upower                # DBus power service (battery status for Waybar)
    acpi                  # CLI for battery / thermal information
    swayosd               # OSD app

    # themes
    catppuccin-gtk
    papirus-icon-theme
    nwg-look
    gnome-themes-extra

    # vulkan
    vulkan-tools   # Vulkan tools to verify Vulkan support
    vulkan-loader  # Vulkan runtime loader for Vulkan applications

    # libraries
    qt5.qtwayland
    libsForQt5.qtwayland
    libsForQt5.qt5ct
    libsForQt5.qtstyleplugin-kvantum
    libcanberra-gtk3
    #   for blackshark-gui
    wayland
    libxkbcommon
    libglvnd
  
    # opengl libraries (for games and other 3D applications)
    stdenv.cc.cc
    zlib
    glib
    libGL
    vulkan-loader
    libx11
    libxext
    libxrandr
    libxrender
    libxcursor
    libxi
    libxfixes
    libxinerama

    p7zip
    cabextract
    zenity
    gdk-pixbuf

    gtk3
    gtk4
    adwaita-icon-theme
    hicolor-icon-theme
    shared-mime-info
    librsvg
    freetype
    fontconfig
    cairo
    pango
    wineWow64Packages.stable
    winetricks

    jq
  ];

  # flatpaks
  services.flatpak.enable = true;
  systemd.services.install-flatpaks = {
    description = "Install Flatpaks";

    wantedBy = [ "multi-user.target" ];
    after = [
      "network-online.target"
      "systemd-resolved.service"
      ];
    wants = [ "network-online.target" ];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };

    path = [
      pkgs.flatpak
      pkgs.curl
      pkgs.coreutils
    ];

    script = ''
      set -euo pipefail

      FLATHUB_APPS=(
        "io.github.Soundux"
        "com.dec05eba.gpu_screen_recorder"
      )

      DIRECT_URLS=(
        "https://github.com/Recol/DLSS-Updater/releases/download/V4.1.8/DLSS_Updater-4.1.8.flatpak"
      )

      flatpak remote-add --if-not-exists flathub \
        https://dl.flathub.org/repo/flathub.flatpakrepo || true

      for app_id in "''${FLATHUB_APPS[@]}"; do
        if ! flatpak install --noninteractive -y --system flathub "$app_id"; then
          echo "Warning: Failed to install $app_id" >&2
        fi
      done

      for url in "''${DIRECT_URLS[@]}"; do
        tmp=$(mktemp -d)

        if ! curl --fail -L -o "$tmp/app.flatpak" "$url"; then
          echo "Warning: Failed to download $url" >&2
        elif ! flatpak install --noninteractive -y --system --reinstall "$tmp/app.flatpak"; then
          echo "Warning: Failed to install flatpak from $url" >&2
        fi

        rm -rf "$tmp"
      done
    '';
  };

  nixpkgs.config.qt5 = {
    enable = true;
    platformTheme = "qt5ct"; 
  };

  programs.gamescope.enable = true;
  programs.gamemode.enable = true;
  programs.bash = {
    enable = true;
    completion.enable = true;
  };

  programs.steam.enable = true;
  hardware.steam-hardware.enable = true;
  systemd.services.steamvr-setcap = {
    description = "Set CAP_SYS_NICE for SteamVR";

    wantedBy = [ "multi-user.target" ];
    after = [ "local-fs.target" ];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = false;
    };

    script = ''
      set -euo pipefail

      found=0

      for home in /home/*; do
        [ -d "$home" ] || continue

        STEAMVR="$home/.local/share/Steam/steamapps/common/SteamVR/bin/linux64/vrcompositor-launcher"

        if [ -f "$STEAMVR" ]; then
          echo "Setting CAP_SYS_NICE on $STEAMVR"
          ${pkgs.libcap}/bin/setcap CAP_SYS_NICE+ep "$STEAMVR"
          found=1
        fi
      done

      if [ "$found" -eq 0 ]; then
        echo "SteamVR launcher not found for any user."
      fi
    '';
  };

  services.cron.enable = true;

  xdg.mime.defaultApplications = {
    "x-scheme-handler/http" = "librewolf.desktop";
    "x-scheme-handler/https" = "librewolf.desktop";
    "text/html" = "librewolf.desktop";
  };

  # start gnome-keyring
  services.gnome.gnome-keyring.enable = true;
}
