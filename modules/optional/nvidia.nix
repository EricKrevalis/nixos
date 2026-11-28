{ settings, config, lib, pkgs, ... }:

# proprietary nvidia driver for wayland and gaming, enabled by the nvidia toggle in flake.nix.
# open = true uses the open kernel modules (Turing/Ampere or newer), still proprietary userspace, not nouveau.
# flicker or broken suspend, set open = false and rebuild.
lib.mkIf settings.nvidia {
  # session.nix runs sessionPreExec right before launching the compositor.
  host.sessionPreExec = ''
    export GBM_BACKEND=nvidia-drm
    export __GLX_VENDOR_LIBRARY_NAME=nvidia
  '';

  # nvidia keeps freed vram pooled, niri climbs toward 1 GiB without this profile (niri wiki, nvidia page).
  environment.etc."nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text =
    builtins.toJSON {
      rules = [
        {
          pattern = { feature = "procname"; matches = "niri"; };
          profile = "Limit Free Buffer Pool On Wayland Compositors";
        }
      ];
      profiles = [
        {
          name = "Limit Free Buffer Pool On Wayland Compositors";
          settings = [ { key = "GLVidHeapReuseRatio"; value = 0; } ];
        }
      ];
    };

  services.xserver.videoDrivers = [ "nvidia" ];

  # nixpkgs loads these only when services.xserver.enable is set, off on a wayland-only session.
  # without nvidia_drm there's no KMS, the compositor drops to the EFI framebuffer.
  # nvidia_uvm softdep skips on the open modules, missing it gives xid 109 context-switch timeouts in games (nixpkgs#334180).
  boot.kernelModules = [ "nvidia_modeset" "nvidia_drm" "nvidia_uvm" ];

  # late-loading nvidia_drm sometimes loses the framebuffer race to simpledrm.
  # ENOMEM on insert, the compositor falls back to a fake 1024x768 output. load in initrd instead.
  boot.initrd.kernelModules = [ "nvidia" ];
  boot.kernelParams = [ "nvidia_drm.fbdev=1" ];

  # early uvm load can still hit ENOMEM, retry until boot memory settles (nixpkgs#334180).
  systemd.services.nvidia-uvm-ensure = {
    after = [ "multi-user.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "nvidia-uvm-ensure" ''
        for i in $(seq 1 5); do
          ${pkgs.kmod}/bin/modprobe nvidia_uvm && exit 0
          sleep 2
        done
        exit 1
      '';
    };
  };

  hardware.nvidia = {
    modesetting.enable = true; # required for wayland, enables explicit sync path
    open = true; # see header for the closed-module fallback
    nvidiaSettings = true;
    #package = config.boot.kernelPackages.nvidiaPackages.stable; # stable branch
    package = config.boot.kernelPackages.nvidiaPackages.latest; # latest branch, has dmabuf mmap on discrete gpus, swapped in to test the firefox flicker

    powerManagement.enable = true; # PROVISIONAL: saves/restores vram so suspend resumes clean, test resume under real load
  };

  # btop finds the gpu only via libnvidia-ml, kept off the linker path on nixos.
  nixpkgs.overlays = [
    (final: prev: {
      btop = prev.symlinkJoin {
        name = "btop";
        paths = [ prev.btop ];
        nativeBuildInputs = [ prev.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/btop --prefix LD_LIBRARY_PATH : /run/opengl-driver/lib
        '';
      };
    })
  ];
}
