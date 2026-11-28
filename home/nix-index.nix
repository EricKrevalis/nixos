{ pkgs, nix-index-database, ... }:

{
  imports = [ nix-index-database.homeModules.nix-index ];

  # an unknown command in zsh names the package that has it.
  # small database, programs only (1.8 MB instead of 112 MB), enough for that lookup and for comma.
  programs.nix-index.package = nix-index-database.packages.${pkgs.stdenv.hostPlatform.system}.nix-index-with-small-db;
  # the module links a database into ~/.cache/nix-index by default, always the full 107 MiB one.
  # the hint and comma carry the small one themselves, so no link.
  programs.nix-index.symlinkToCacheHome = false;

  # `, cmd` runs a program from nixpkgs once without installing it.
  programs.nix-index-database.comma.enable = true;
}
