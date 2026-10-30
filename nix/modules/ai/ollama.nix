_: {
  flake.modules.nixos.ollama = { pkgs, ... }: {

    #environment.systemPackages = [ pkgs.ollama ];

    services.ollama = {
      enable = true;
      package = pkgs.ollama-cuda;
      loadModels = [
        "qwen3.5:9b"
        "deepseek-r1:8b"
      ];
    };
  };
}
