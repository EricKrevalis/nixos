{ settings, lib, ... }:

# screen and webcam recording, enabled by the recording toggle in flake.nix.
lib.mkIf settings.recording {
  # enableVirtualCamera stays off, its kernel module would compile locally against the surface kernel.
  programs.obs-studio.enable = true;
}
