{ settings, ... }:

{
  networking.hostName = settings.hostname;
  networking.networkmanager.enable = true; # ships nmtui for terminal Wi-Fi management
  networking.modemmanager.enable = false; # no cellular modem, networkmanager enables it by default

  # nsncd keeps no cache, no restart needed per resolv.conf rewrite.
  # otherwise the rewrites at boot (networkmanager, tailscale) hit its start limit, nixpkgs#563122.
  networking.resolvconf.extraConfig = "libc_restart=:";

  # closed on the lan. reachable only over tailscale (work toggle), filtered by the tailscale policy (docs/phone.md),
  # and only with a key listed for the host, e.g. the phone key in hosts/desktop/configuration.nix.
  services.openssh = {
    enable = true;
    openFirewall = false;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      AuthenticationMethods = "publickey";
      PermitRootLogin = "no";
      AllowUsers = [ settings.username ];
    };
  };
}
