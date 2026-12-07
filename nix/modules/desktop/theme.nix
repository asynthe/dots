_: {
  flake.modules.nixos.theme = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      adwaita-icon-theme
    ];

    environment.sessionVariables = {
      GTK_THEME = "adw-gtk3-dark";
      QT_QPA_PLATFORMTHEME = "gtk3";
      # QT_QPA_PLATFORMTHEME=gtk3 makes Qt apps (Mixxx, qBittorrent, emulators) open GTK's
      # file chooser, which reads org.gtk.Settings.FileChooser through GSettings. Without a
      # desktop environment no schemas are on XDG_DATA_DIRS, and GLib aborts the app the
      # moment that dialog opens. GTK apps carry their own; these are for everyone else.
      XDG_DATA_DIRS = [
        "${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}"
        "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}"
      ];
    };
  };
}
