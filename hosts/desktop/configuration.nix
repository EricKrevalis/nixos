{ settings, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  # phone ssh, see docs/phone.md. only from the phone's tailnet addresses, terminal only, no forwarding.
  users.users.${settings.username}.openssh.authorizedKeys.keys = [
    ''restrict,pty,from="100.113.174.124,fd7a:115c:a1e0::fb36:ae7d" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAU1V8/UpjRQklJgCynzANaUcRPHpRpRMDL7hNp8XhaL iphone-webssh''
  ];

  # services.printing.enable = true; # no printer on this machine, uncomment to add one

  # daemon for the goxlr, mic gain/type/routing, the device holds no usable config on its own.
  # started at login by the module's xdg autostart entry, niri.service pulls in the autostart target.
  services.goxlr-utility.enable = true;

  # internal drives, always present on this machine.
  fileSystems."/run/media/eric/work" = {
    device = "/dev/disk/by-label/work";
    fsType = "ext4";
    options = [ "defaults" "nofail" ];
  };
  fileSystems."/run/media/eric/games" = {
    device = "/dev/disk/by-label/games";
    fsType = "ext4";
    options = [ "defaults" "nofail" ];
  };

  system.stateVersion = "26.05";
}
