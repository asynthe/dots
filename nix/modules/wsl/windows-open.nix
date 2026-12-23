_: {
  # Links open in the Windows Firefox (the work profile), files and folders in Explorer.
  flake.modules.nixos.windows-open =
    { lib, pkgs, ... }:
    let
      profile = "work";
      profiles = map (line: lib.head (lib.splitString " " line)) (
        lib.filter (line: line != "" && !lib.hasPrefix "#" line) (
          lib.splitString "\n" (builtins.readFile ../../../config/firefox/profiles.txt)
        )
      );

      firefox = pkgs.writeShellScriptBin "firefox" ''
        exec "/mnt/c/Program Files/Mozilla Firefox/firefox.exe" -P ${profile} "$@"
      '';

      xdg-open = pkgs.writeShellScriptBin "xdg-open" ''
        for target in "$@"; do
          if [[ -e $target ]]; then
            /mnt/c/Windows/explorer.exe "$(/bin/wslpath -w "$target")"
          else
            ${lib.getExe firefox} --new-tab "$target"
          fi
        done
        exit 0 # explorer.exe exits 1 even when it opened the window
      '';
    in
    {
      assertions = [
        {
          assertion = lib.elem profile profiles;
          message = "windows-open: Firefox profile ${profile} is not in config/firefox/profiles.txt";
        }
      ];

      environment.systemPackages = [
        firefox
        xdg-open
      ];
      environment.variables.BROWSER = "xdg-open";
    };
}
