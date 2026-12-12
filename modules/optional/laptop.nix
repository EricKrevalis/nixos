{ settings, pkgs, lib, ... }:

# laptop-specific tooling, enabled by the laptop toggle in flake.nix.
lib.mkIf settings.laptop {
  # backlight control for the brightness keys in home/optional/laptop.nix.
  environment.systemPackages = [ pkgs.brightnessctl ];
  # battery state for ashell's bar and menu, it reads it from upower over d-bus.
  services.upower.enable = true;
}
