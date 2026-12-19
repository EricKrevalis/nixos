{ settings, pkgs, ... }:

{
  services.udisks2.enable = true; # drive mounting backend, needed for USB automount and udisksctl

  programs.thunar = {
    enable = true;
    plugins = with pkgs; [ thunar-volman thunar-archive-plugin ];
  };
  services.gvfs.enable = true;    # trash, MTP devices, network locations
  services.tumbler.enable = true; # thumbnail generation
  # local vfs in boot activation, keeps gvfsd from leaving a dead ~/.gvfs.
  systemd.services."home-manager-${settings.username}".environment.GIO_USE_VFS = "local";

  # watches the ssds' smart values, new errors or a lower spare land in the journal.
  # long self-test on the 1st of each month at 03:00, the saved state runs a missed one after the next boot.
  # warnings pop up in the session until cleared, home/disk-health.nix.
  services.smartd = {
    enable = true;
    defaults.monitored = "-a -s L/../01/./03";
    extraOptions = [ "--savestates=/var/lib/smartd/" ];
  };
  systemd.services.smartd.serviceConfig.StateDirectory = "smartd";

  services.fwupd.enable = false; # enable to flash device firmware via lvfs then set false again, the flash persists on the device
}
