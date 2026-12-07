_: {
  # Launched as `es-de`: state goes to XDG_DATA_HOME instead of ~/ES-DE, and
  # it runs on the dGPU so every emulator it spawns inherits the offload.
  flake.modules.nixos.emulation-station =
    { pkgs, ... }:
    let
      emulation-station-bin = pkgs.appimageTools.wrapType2 {
        pname = "es-de";
        version = "3.5.0";
        src = pkgs.fetchurl {
          url = "https://gitlab.com/es-de/emulationstation-de/-/package_files/357718352/download";
          hash = "sha256-q8KZmhI4X4V3W9P5hvqJHHa2nfN5H3wS5MeDzzw2MPU=";
        };
      };
      emulation-station = pkgs.writeShellScriptBin "es-de" ''
        export ESDE_APPDATA_DIR="''${ESDE_APPDATA_DIR:-''${XDG_DATA_HOME:-$HOME/.local/share}/ES-DE}"
        if command -v nvidia-offload >/dev/null; then
            exec nvidia-offload ${emulation-station-bin}/bin/es-de "$@"
        fi
        exec ${emulation-station-bin}/bin/es-de "$@"
      '';
    in
    {
      assertions = [
        {
          assertion = pkgs.stdenv.hostPlatform.isx86_64 && pkgs.stdenv.hostPlatform.isLinux;
          message = "emulation-station: AppImage is only available for x86_64-linux";
        }
      ];
      environment.systemPackages = [
        emulation-station
        (pkgs.makeDesktopItem {
          name = "es-de";
          desktopName = "ES-DE";
          comment = "Emulator frontend";
          exec = "es-de";
          icon = "applications-games";
          categories = [ "Game" ];
        })
      ];
    };
}
