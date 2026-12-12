{ lib, ... }:

{
  imports = [ ./hardware-configuration.nix ];

  # the generated 0022 masks leave /boot and the random seed world readable, bootctl warns on every boot.
  fileSystems."/boot".options = lib.mkForce [ "fmask=0077" "dmask=0077" ];

  # longterm is the lts line, stable follows the newest kernel.
  hardware.microsoft-surface.kernelVersion = "longterm";

  # touch, pen and performance profile switching are already on by default, nothing to set here.

  # platform_profile has no udev device, permissions get widened directly for user access.
  systemd.tmpfiles.rules = [
    "z /sys/firmware/acpi/platform_profile 0664 root users - -"
  ];

  # the power key only wakes, sleep goes through the lid or the power menu.
  # a sleep right after a wake hangs in the surface touch driver, the screen freezes (linux-surface/linux-surface#2299).
  services.logind.settings.Login.HandlePowerKey = "ignore";

  # TLP not enabled: known to cause problems on Surface hardware unless hand-tuned.

  # worn battery, it dies at a reported 10% even at idle. two full drains showed it, 2026-12.
  # save to disk at 15%, upower wants both warning levels above that.
  services.upower = {
    percentageAction = 15;
    percentageCritical = 20;
    percentageLow = 25;
  };

  system.stateVersion = "26.05";
}
