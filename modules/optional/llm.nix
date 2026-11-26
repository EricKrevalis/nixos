{ settings, lib, pkgs, ... }:

# local language models, enabled by the llm toggle in flake.nix.
# nvidia hosts run the server on the gpu, every other host only gets the client.
lib.mkIf settings.llm (
  if settings.nvidia then {
    services.ollama = {
      enable = true;
      package = pkgs.ollama-cuda;
    };

    # cuda is unfree, cache.nixos.org never has ollama-cuda. this cache does.
    # nix only knows about it after a switch, so the first enable passes it by hand:
    # nrs --option extra-substituters https://cache.nixos-cuda.org --option extra-trusted-public-keys <key below>
    nix.settings = {
      substituters = [ "https://cache.nixos-cuda.org" ];
      trusted-public-keys = [ "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=" ];
    };
  } else {
    # plain ollama from cache.nixos.org, no local server.
    # talks to a server on another machine: OLLAMA_HOST=<host>:11434 ollama run <model>
    environment.systemPackages = [ pkgs.ollama ];
  }
)
