{ ... }:

{
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # boot menu and /boot hold the 10 newest generations, older ones stay in the store until nix.gc
  boot.loader.systemd-boot.configurationLimit = 10;
}
