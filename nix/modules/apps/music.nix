_: {
  flake.modules.nixos.music =
    { lib, pkgs, ... }:
    let
      # Mixxx keeps everything in ~/.mixxx unless told otherwise: settings, its library
      # database and logs go to ~/.config/mixxx instead (setup.sh moves an old ~/.mixxx).
      # libfaad is loaded at runtime for AAC/M4A and is not in nixpkgs' wrapper.
      # The music folder itself is in Mixxx's database (Preferences > Library):
      # ~/archive/music/TIDAL for now, ~/archive/music later (use "Relink" when it moves).
      mixxx = pkgs.symlinkJoin {
        name = "mixxx-${pkgs.mixxx.version}";
        paths = [ pkgs.mixxx ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/mixxx \
            --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ pkgs.faad2 ]} \
            --add-flags '--settings-path "''${XDG_CONFIG_HOME:-$HOME/.config}/mixxx"'
        '';
      };
    in
    {
      environment.systemPackages = with pkgs; [
        cava
        cliamp
        cmus
        mixxx
        mpd
        ncmpcpp
        rmpc
        spek
      ];
    };
}
