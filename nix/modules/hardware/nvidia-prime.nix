_: {
  flake.modules.nixos.nvidia-prime =
    { config, pkgs, ... }:
    let
      eglVendors = "/run/opengl-driver/share/glvnd/egl_vendor.d";

      # The stock offload command, plus pointing EGL back at NVIDIA: the session defaults to Mesa below.
      nvidia-offload = pkgs.writeShellScriptBin "nvidia-offload" ''
        export __NV_PRIME_RENDER_OFFLOAD=1
        export __NV_PRIME_RENDER_OFFLOAD_PROVIDER=NVIDIA-G0
        export __GLX_VENDOR_LIBRARY_NAME=nvidia
        export __VK_LAYER_NV_optimus=NVIDIA_only
        export __EGL_VENDOR_LIBRARY_FILENAMES=${eglVendors}/10_nvidia.json
        exec "$@"
      '';
    in
    {
      services.xserver.videoDrivers = [ "nvidia" ];
      hardware.graphics = {
        enable = true;
        enable32Bit = true;
      };

      hardware.nvidia = {
        modesetting.enable = true;
        nvidiaSettings = true;
        open = true;
        package = config.boot.kernelPackages.nvidiaPackages.latest;
        powerManagement.enable = true;
        powerManagement.finegrained = true;
      };

      hardware.nvidia.prime = {
        offload.enable = true;
        offload.enableOffloadCmd = false; # replaced by the one above
        intelBusId = config.sys.gpu.intelBusId;
        nvidiaBusId = config.sys.gpu.nvidiaBusId;
      };

      # glvnd tries 10_nvidia before 50_mesa, so every EGL client (Hyprland, Qt apps,
      # Firefox) loaded NVIDIA's EGL and held /dev/nvidia0 open. All outputs are on the
      # iGPU and Mesa renders the desktop anyway; with only Mesa loaded the dGPU can
      # runtime-suspend (~6 W idle). Vulkan (Proton/DXVK) is unaffected and still picks
      # the dGPU; EGL/GL apps get it through nvidia-offload.
      environment.sessionVariables.__EGL_VENDOR_LIBRARY_FILENAMES = "${eglVendors}/50_mesa.json";

      assertions = [
        {
          assertion = config.sys.gpu.intelBusId != "" && config.sys.gpu.nvidiaBusId != "";
          message = "nvidia-prime: set sys.gpu.intelBusId and sys.gpu.nvidiaBusId";
        }
      ];

      environment.systemPackages = [
        nvidia-offload
      ]
      ++ (with pkgs; [
        nvtop
        mesa-demos
      ]);
    };
}
