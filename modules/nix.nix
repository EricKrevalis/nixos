{ settings, ... }:

{
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
    # community cache for unfree stuff cache.nixos.org skips: claude-code, steam, unrar.
    # no surface kernel on it either, that one still compiles locally.
    substituters = [ "https://nix-community.cachix.org" ];
    trusted-public-keys = [ "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs=" ];
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  # nicer rebuilds behind nrs/nrb: build progress tree, package diff after the switch, sudo only to activate.
  # NH_FLAKE for plain nh commands. cleanup stays with nix.gc above, nh's own clean is off.
  programs.nh = {
    enable = true;
    flake = settings.repoPath;
  };

  # no channels, <nixpkgs> resolves through the flake.
  # also drops the nix-channel command. the old root channel link stays until removed by hand.
  nix.channel.enable = false;

  sops.age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
}
