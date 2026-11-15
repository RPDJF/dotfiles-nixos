{ config, lib, pkgs, ... }:

let
  hyprlandPkgs = import (builtins.fetchTarball {
    url = "https://github.com/NixOS/nixpkgs/archive/3ec636362e1816bc2f0888fa0fa2c69f1bc9e504.tar.gz";
    sha256 = "sha256-rZLrzrC6i+jnTAlvPZHogKDulY7WWDEv9hJeHieO7Zw=";
  }) {
    inherit (pkgs.stdenv.hostPlatform) system;
    config = pkgs.config;
  };

in
{
programs.hyprland = {
  enable = true;
  withUWSM = true;
  xwayland.enable = true;

  package = hyprlandPkgs.hyprland;
};
  environment.sessionVariables = {
    WLR_NO_HARDWARE_CURSORS = "1";
    HYPRLAND_NO_HARDWARE_CURSORS = "1";
    NIXOS_OZONE_WL = "1";
    MOZ_ENABLE_WAYLAND = "1";

    # used in ./home/.config/hypr/loadHyprlandPlugins.sh to find plugins installed by nix; will search for libraries with names like libhypr*.so
    HYPRPLUGIN_DIR = "/run/current-system/sw/lib";

  };

  programs.dconf = {
    enable = true;
    profiles.user.databases = [{
      settings."org/gnome/desktop/interface" = {
       color-scheme = "prefer-dark";
       gtk-theme = "catppuccin-frappe-blue-standard";
      };
      locks = [ "/org/gnome/desktop/interface/color-scheme" ];
    }];
  };

  services.displayManager.regreet = {
    enable = true;
    theme.name = "Adwaita-dark";
  };

  services.greetd = {
    enable = true;

    settings = {
      default_session = {
        command = "${pkgs.cage}/bin/cage -s -- ${pkgs.regreet}/bin/regreet";
        user = "greeter";
      };
    };
  };

  security.pam.services.greetd.enableGnomeKeyring = true;

  environment.sessionVariables.GTK_USE_PORTAL = "1";
  qt = {
    enable = true;
    platformTheme = "gnome";
    style = "adwaita-dark";
  };

  environment.systemPackages = with pkgs; [
    waybar
    hyprlock
    hypridle
    hyprshot
    mpvpaper
    hyprpolkitagent

    # Themes
    adwaita-qt
    adwaita-qt6
    adwaita-icon-theme
    gsettings-desktop-schemas
    dconf

    # GTK theme
    adw-gtk3
  ] ++ (with pkgs.hyprlandPlugins; [
    # hyprbars
  ]);

  services.libinput.enable = true;
  services.displayManager.defaultSession = "hyprland-uwsm";
}