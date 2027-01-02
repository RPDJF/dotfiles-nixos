{
  pkgs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ./network.nix
  ];

  boot.loader.limine.extraEntries = ''
    /Windows 11
      protocol: efi
      path: guid(415a562f-dced-4476-9648-b3e047545c52):/EFI/Microsoft/Boot/bootmgfw.efi
  '';

  environment.variables = {
    __VK_LAYER_NV_optimus = "NVIDIA_only";
    LIBVA_DRIVER_NAME = "nvidia";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
    __NV_PRIME_RENDER_OFFLOAD = "1";
    WINEDLLOVERRIDES = "nvapi64,nvapi=n,b";
    PROTON_ENABLE_NVAPI = "1";
    __GL_SHADER_DISK_CACHE = "1";
    __GL_SHADER_DISK_CACHE_SIZE = "10737418240";
    DXVK_NVAPI_ALLOW_OTHER_DRIVERS = "0";
    PROTON_HIDE_NVIDIA_GPU = "0";
    PROTON_ENABLE_WAYLAND = "1";
    DXVK_HDR = "1";
    PROTON_ENABLE_HDR = "1";
    PROTON_FORCE_HDR = "1"; # detection doesn't work for my screen with proton ge 11.x, was working on ge 10.34
    LOW_LATENCY_LAYER = "1";
    ENABLE_HDR_WSI = "1";
    PROTON_USE_NTSYNC = "1";
    SteamDeck = "0";
    __GL_GSYNC_ALLOWED = "1";
    __GL_VRR_ALLOWED = "1";
    NVD_BACKEND = "direct";
    WINEESYNC = "1";
    WINEFSYNC = "1";
    WINE_CPU_TOPOLOGY = "16:0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15"; # 16 threads, 0-15 vcaches

    # Update NVIDIA DLL (fix DLSS in some games)
    DXVK_ENABLE_NVAPI = "1";
    PROTON_ENABLE_NGX_UPDATER = "1";
    PROTON_DLSS_UPGRADE = "1";
    PROTON_STREAMLINE_UPGRADE = "1";
    PROTON_NVIDIA_LIBS = "1";
    PROTON_NVIDIA_LIBS_NO_32BIT = "1";
    PROTON_LOCAL_SHADER_CACHE = "1";
    DXVK_NVAPI_DRS_NGX_DLSS_SR_OVERRIDE = "on";
    DXVK_NVAPI_DRS_NGX_DLSS_RR_OVERRIDE = "on";
    DXVK_NVAPI_DRS_NGX_DLSS_FG_OVERRIDE = "on";
    DXVK_NVAPI_DRS_NGX_DLSS_SR_OVERRIDE_RENDER_PRESET_SELECTION = "render_preset_latest";
    DXVK_NVAPI_DRS_NGX_DLSS_RR_OVERRIDE_RENDER_PRESET_SELECTION = "render_preset_latest";
    DXVK_NVAPI_DRS_NGX_DLSS_FG_OVERRIDE_RENDER_PRESET_SELECTION = "render_preset_latest";
  };

  environment.systemPackages = with pkgs; [
    nvidia-vaapi-driver
    bs-manager # beat saber moding
    prismlauncher # Free, open source launcher for Minecraft
    polychromatic # Razer device management software
    razer-cli # Razer device management
    wayvr # OpenXR interface
  ];
  # Enable support for Razer devices
  hardware.openrazer.enable = true;
  hardware.openrazer.users = [ "ruipa" ];

  # VR gayming (disabled 2026.12.26 - broken in last nixos build)
  #services.wivrn = {
  #  enable = true;
  #  openFirewall = true;
  #  package = pkgs.wivrn.override {
  #    cudaSupport = true;
  #  };
  #};
  #services.monado = {
  #  enable = true;
  #  defaultRuntime = true; # Register as default OpenXR runtime
  #};

  # Virtualbox
  # virtualisation.virtualbox.host.enable = true;
  # users.extraGroups.vboxusers.members = [ "ruipa" ];

  # locales
  # Set your time zone.
  time.timeZone = "Europe/Zurich";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  console.keyMap = "us";

  # Enable the X11 windowing system.
  services.xserver.xkb.layout = "us";
  services.xserver.xkb.variant = "";
}
