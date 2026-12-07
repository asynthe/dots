_: {
  flake.modules.nixos.ollama =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      nvidia = config.sys.gpu.nvidia;
    in
    {
      # CUDA build (from the nixos-cuda cache) with the nvidia driver, CPU build otherwise.
      sys.cudaCache = lib.mkIf nvidia true;

      services.ollama = {
        enable = true;
        package = if nvidia then pkgs.ollama-cuda else pkgs.ollama;
        loadModels = [
          "qwen3.5:9b"
          "deepseek-r1:8b"
        ];
      };
    };
}
