{
  lib,
  pkgs,
  ...
}:

let
  rawId = builtins.readFile "/etc/machine-id";
  cleanId = lib.strings.removeSuffix "\n" rawId;

  saltPath = "/etc/nixos/machine-id-salt.txt";
  rawSalt = builtins.tryEval (builtins.readFile saltPath);
  salt = if rawSalt.success then lib.strings.removeSuffix "\n" rawSalt.value else "";

  hashedId = builtins.hashString "sha256" (salt + cleanId);
in
{
  imports = [
    ./profiles/${hashedId}/profile.nix
    ./environment.nix
    ./packages.nix
    ./desktop-manager.nix
    ./users.nix
    ./fonts.nix
    ./boot-animation.nix
    ./extra-hosts.nix
  ];

  system.stateVersion = "25.11";

  boot.loader.grub.enable = false;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.limine.enable = true;

  nix.settings = {
    # multi threaded nix buiild
    max-jobs = "auto";
    cores = 0;

    experimental-features = [
      "nix-command"
      "flakes"
    ];
  };

  security.polkit.enable = true; # for vscode

  # Automatically install system updates daily
  system.autoUpgrade = {
    enable = true;
    allowReboot = false;
    dates = "11:00"; # UTC = 4am PDT / 3am PST
  };

  # Run garbage collection on a weekly basis to avoid filling up disk
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  boot.kernelPackages = pkgs.linuxPackages_zen;

  programs.direnv.enable = true;

  # dns caching
  networking.nameservers = [ "192.168.1.5" ];
  networking.search = [ "local.ruinfo.dev" ];
  services.resolved.enable = true;
  services.resolved.settings.Resolve = {
    FallbackDNS = [ ];
    ResolveUnicastSingleLabel = true;
  };

  xdg.portal = {
    enable = true;

    extraPortals = with pkgs; [
      xdg-desktop-portal-hyprland
      xdg-desktop-portal-gnome
      xdg-desktop-portal-gtk
    ];

    config = {
      common = {
        default = [
          "hyprland"
          "gtk"
        ];
        "org.freedesktop.impl.portal.Settings" = "gtk";
      };

      hyprland = {
        "org.freedesktop.impl.portal.FileChooser" = [ "gnome" ];
      };
    };
  };
}
