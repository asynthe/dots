_: {
  flake.modules.nixos.firefox = { lib, pkgs, ... }: {
    programs.firefox = {
      enable = true;
      autoConfigFiles = [
        "${pkgs.arkenfox-userjs}/user.cfg"
        "${../../../config/firefox/common.cfg}"
      ];
      policies.SearchEngines.Default = "DuckDuckGo";
      # config/firefox/addons.txt: "<id> <slug>" per line, shared with
      # scripts/setup/setup.sh for non-NixOS hosts.
      policies.ExtensionSettings =
        let
          lines = lib.filter (l: l != "" && !lib.hasPrefix "#" l) (
            map lib.trim (lib.splitString "\n" (builtins.readFile ../../../config/firefox/addons.txt))
          );
          fields = l: lib.filter (f: f != "") (lib.splitString " " l);
          entry =
            l:
            let
              f = fields l;
              slug = builtins.elemAt f 1;
            in
            lib.nameValuePair (builtins.head f) {
              install_url = "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
              installation_mode = "force_installed";
            };
        in
        builtins.listToAttrs (map entry lines);
    };

    environment.systemPackages = [ pkgs.dejsonlz4 ];

    # Without these, xdg-open picks whichever browser sorts first (chromium).
    xdg.mime.defaultApplications = {
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
      "text/html" = "firefox.desktop";
      "application/xhtml+xml" = "firefox.desktop";
    };
  };
}
