_: {
  flake.modules.nixos.screenrecord =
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
      programs.obs-studio = {
        enable = true;

        # Nvidia hardware acceleration when the nvidia driver is in use.
        package = pkgs.obs-studio.override { cudaSupport = nvidia; };

        plugins = with pkgs.obs-studio-plugins; [
          wlrobs
          obs-backgroundremoval
          obs-pipewire-audio-capture
          obs-vaapi # optional AMD hardware acceleration
          obs-gstreamer
          obs-vkcapture
        ];
      };

      sys.cudaCache = lib.mkIf nvidia true;

      programs.gpu-screen-recorder = {
        enable = true;
        ui.enable = true;
      };

      environment.systemPackages = with pkgs; [
        libnotify
      ];
    };
}
