{
  description = "NixOS configuration for desktop and surface";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      # one nixpkgs in the lock instead of two. its modules use the system one anyway.
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # prebuilt package index for command-not-found and comma, refreshed weekly upstream.
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, sops-nix, stylix, nixos-hardware, nix-index-database, ... }:
    let
      lib = nixpkgs.lib;

      # shared by every host, per-host blocks override these.
      common = rec {
        username = "eric";
        # the clone's working folder. niri's config include, the nvim config link, nrs/nrb and initDev point here.
        repoPath = "/home/${username}/.config/nixos";
        timezone = "Europe/Berlin";
        locale = "en_US.UTF-8";
        gitName = "Eric Krevalis";
        gitEmail = "eric.krevalis@gmail.com";
        # "<host>" = "<key filename in ~/.ssh>", per-host blocks can extend this.
        sshIdentities = {
          "github.com" = "id_ed25519_github";
        };
        gaming = false; # steam, gamescope, gamemode, vesktop
        work = false; # eduvpn, teams, zotero, bun, tailscale
        nvidia = false; # the proprietary nvidia gpu stack
        arkenfox = false; # arkenfox-hardened firefox, needs manual uBlock and exception upkeep
        laptop = false; # brightness keys, battery via upower, performance profile menu
        llm = false; # ollama, gpu server on nvidia hosts, client only everywhere else
        recording = false; # obs studio for screen and webcam recording
      };

      # one mkHost call per machine. settings is common merged with the host's overrides.
      # threaded to every module via specialArgs.
      mkHost = settings: lib.nixosSystem {
        system = settings.system or "x86_64-linux";
        specialArgs = { inherit settings; };
        modules = [
          ./modules
          ./hosts/${settings.hostname}/configuration.nix
          sops-nix.nixosModules.sops
          stylix.nixosModules.stylix
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "backup";
            home-manager.extraSpecialArgs = { inherit settings nix-index-database; };
            home-manager.users.${settings.username}.imports = [
              ./home
              ./hosts/${settings.hostname}/home.nix
            ];
          }
        ] ++ lib.optional (settings.hostname == "surface") nixos-hardware.nixosModules.microsoft-surface-pro-intel;
      };
    in
    {
      nixosConfigurations = {
        # role toggles always listed, unused ones at false. hardware toggles only on hosts with that hardware.
        desktop = mkHost (common // {
          hostname = "desktop";
          gaming = true;
          work = true;
          nvidia = true; # RTX 3060 Ti
          arkenfox = true;
          llm = false;
          recording = false;
          sshIdentities = common.sshIdentities // {
            "git.haw-hamburg.de" = "id_ed25519_haw";
          };
        });

        surface = mkHost (common // {
          hostname = "surface";
          gaming = true;
          work = true;
          arkenfox = true;
          laptop = true;
          llm = false;
          recording = false;
          sshIdentities = common.sshIdentities // {
            "git.haw-hamburg.de" = "id_ed25519_haw";
          };
        });

        # starter host for a fork, uncomment after generating hosts/nixos/hardware-configuration.nix.
        # every toggle spelled out at false, so a fork sees the full list. common defaults them the same way.
        # nixos = mkHost (common // {
        #   hostname = "nixos";
        #   gaming = false;
        #   work = false;
        #   nvidia = false;
        #   arkenfox = false;
        #   laptop = false;
        #   llm = false;
        #   recording = false;
        # });
      };

      # starter for a fork, copy this repo with:
      #   nix flake init -t github:EricKrevalis/nixos
      # the template is this whole repo. delete hosts/desktop and hosts/surface, set your values in common, start from the nixos host entry.
      templates.default = {
        path = ./.;
        description = "niri desktop flake, start from the hosts/nixos starter host";
      };

      # per-project devShell starter files, see templates/devshell/.
      # copied in with initDev, home/shell.nix.
      templates.devshell = {
        path = ./templates/devshell;
        description = "flake devShell scaffold, direnv-ready, uncomment the languages you need";
      };
    };
}
