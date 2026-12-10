{ settings, pkgs, lib, ... }:

# laptop-specific tooling, enabled by the laptop toggle in flake.nix.
lib.mkIf settings.laptop {
  # backlight control for the brightness keys in home/optional/laptop.nix.
  environment.systemPackages = [ pkgs.brightnessctl ];
  # battery state for ashell's bar and menu, it reads it from upower over d-bus.
  services.upower.enable = true;
  # the power key only wakes, sleep goes through the lid or the power menu.
  # a sleep right after a wake hangs in the surface touch driver, the screen freezes (linux-surface/linux-surface#2299).
  services.logind.settings.Login.HandlePowerKey = "ignore";
}
