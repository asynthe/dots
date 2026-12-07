_: {
  flake.modules.nixos.hyprland = { pkgs, ... }: {
    programs.hyprland = {
      enable = true;
      withUWSM = true;
    };

    systemd.packages = [ pkgs.hyprpolkitagent ];
    systemd.user.services.hyprpolkitagent.wantedBy = [ "graphical-session.target" ];

    environment.systemPackages = with pkgs; [

      brightnessctl
      fuzzel
      rofi
      walker
      elephant
      gromit-mpx
      hypridle
      hyprshot
      mako
      libnotify
      playerctl
      ripdrag
      socat
      wl-clipboard

      awww
      waypaper
      linux-wallpaperengine
      mpvpaper
      ffmpeg-full # the same package base/cli.nix installs: one ffmpeg, no buildEnv collision

      hyprpolkitagent
      adw-gtk3
    ];
  };
}
