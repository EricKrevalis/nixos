{ settings, config, lib, pkgs, ... }:

{
  # session launch hook, inter-module wiring rather than a user-facing switch.
  # the launch below stays gpu-agnostic, optional/nvidia.nix fills this.
  options.host.sessionPreExec = lib.mkOption {
    type = lib.types.lines;
    default = "";
    description = "shell run in the login shell right before the compositor launches";
  };

  config = {
    # autologin tty1 then exec niri, no display manager.
    # launch is system level via loginShellInit, independent of the login shell.
    # config lives home side, home/niri.nix and configs/niri.
    # its module also sets up the portals, gnome for screen capture and gtk for the rest.
    programs.niri = {
      enable = true;
      # file dialogs stay on the gtk portal, keeps nautilus out.
      useNautilus = false;
    };
    # the niri module turns this on by default. off, no app here needs a keyring yet.
    services.gnome.gnome-keyring.enable = false;
    # x11 apps (steam, proton games). niri starts it on demand when it is on PATH.
    environment.systemPackages = [ pkgs.xwayland-satellite ];
    # the graphical-desktop base turns on speech-dispatcher, it drags in 700+ MiB of tts voices.
    services.speechd.enable = false;
    # discord clients (vesktop) try speech-dispatcher unless False, with speechd off each start dumps core.
    environment.sessionVariables.NIXOS_SPEECH = "False";

    services.getty.autologinUser = settings.username;
    environment.loginShellInit = ''
      if [ -z "$WAYLAND_DISPLAY" ] && [ "$XDG_VTNR" = 1 ]; then
        ${config.host.sessionPreExec}
        # electron/chromium apps render on wayland instead of xwayland.
        export NIXOS_OZONE_WL=1
        # niri-session imports this environment into the user manager, then runs niri.service.
        # -l skips its login shell re-exec, already in one here. without it the re-exec reruns this block and loops.
        exec niri-session -l
      fi
    '';

    # accelerated GL for wayland, every gpu needs this.
    hardware.graphics.enable = true;

    # graphical polkit agent for gui apps needing elevation, cli falls back to pkttyagent.
    security.soteria.enable = true;
    # software drawing for the password dialog, gtk4's vulkan default wakes ~100 times a second on nvidia.
    systemd.user.services.polkit-soteria.environment.GSK_RENDERER = "cairo";

    # lets swaylock verify the password and unlock, without it the session is a one-way trap.
    security.pam.services.swaylock = { };
  };
}
