{ ... }:

# system entry point, every host imports this.
# one file per domain, always on. optional/ holds the toggled modules.
# each gated on its settings.* boolean from flake.nix.
{
  imports = [
    ./boot.nix # systemd-boot
    ./memory.nix # swap file, zswap, systemd-oomd on user slices
    ./network.nix # networkmanager, openssh
    ./locale.nix # timezone, locale split
    ./session.nix # tty autologin, niri launch, soteria, swaylock pam, launch hook
    ./audio.nix # pipewire, bluetooth
    ./storage.nix # thunar, udisks2, gvfs, tumbler, fwupd
    ./fonts.nix # atkinson hyperlegible, nerd symbols, noto fallbacks
    ./stylix.nix # stylix, gruvbox base16 bundle, fonts
    ./packages.nix # neovim, git, cli tools, screenshot stack, archive stack, toolchains
    ./containers.nix # rootless podman
    ./users.nix # user account, zsh
    ./nix.nix # flakes, caches, gc, channels off, sops key path
    ./optional/gaming.nix # steam, gamescope, gamemode, vesktop
    ./optional/nvidia.nix # nvidia driver, session env, vram profile for niri, btop wrapper
    ./optional/work.nix # eduvpn, teams
    ./optional/laptop.nix # brightnessctl
    ./optional/llm.nix # ollama, gpu server on nvidia, client only elsewhere
    ./optional/recording.nix # obs studio
  ];
}
