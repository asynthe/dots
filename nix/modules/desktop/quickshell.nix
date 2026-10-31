_: {
  flake.modules.nixos.quickshell = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      quickshell
      qt6.qtdeclarative
      # The desktop icons open files and .desktop shortcuts with `gio launch` / `gio open`.
      glib
    ];
  };
}
