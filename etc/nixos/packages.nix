{ config, lib, pkgs, ... }:

let
  # Fetch nix-flatpak using builtins so imports don't depend on pkgs
  nix-flatpak = builtins.fetchTarball {
    url = "https://github.com/gmodena/nix-flatpak/archive/refs/tags/v0.8.0.tar.gz";
    sha256 = "sha256-OsZ/I7v3ArCrk0XOUvkiU1dFtGtE1qZTHRGjvBXIKUU=";
  };

  custom-app-blackshark-linux = pkgs.callPackage ./custom-apps/app-blackshark-linux.nix { };
in
{
  imports = [
    "${nix-flatpak}/modules/nixos.nix"
  ];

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
    (callPackage ./custom-apps/app-americas-launcher.nix { })
    (callPackage ./custom-apps/app-serein-discord.nix { })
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
    nvtop                 # NVIDIA GPU monitoring tool (like htop for GPUs)
    usbutils              # USB device utilities (lsusb, usb-devices, etc.)
  
    # Applications
    discord
    imv
    swappy
    aseprite
    whatsapp-electron
    librewolf
    ladybird # for dev
    ungoogled-chromium # for dev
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

  # Declarative flatpak setup via nix-flatpak
  services.flatpak = {
    enable = true;
    packages = [
      "com.dec05eba.gpu_screen_recorder"
    ];
    uninstallUnmanaged = true;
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