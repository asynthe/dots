{ inputs, ... }:
{
  # scroll: a Sway fork with a scrolling tiling layout (github:dawsers/scroll).
  # Config: config/scroll/config, linked to ~/.config/scroll by scripts/setup/setup.sh.
  # tty1 still autostarts Hyprland (config/zsh/.zprofile); from another tty, `wm-scroll`
  # runs it under uwsm with desktop name "scroll" (session env: config/uwsm/env-scroll).
  flake.modules.nixos.scroll =
    { pkgs, ... }:
    {
      imports = [ inputs.scroll-flake.nixosModules.default ];

      programs.scroll = {
        enable = true;
        # The flake's scroll-stable (latest tagged release; scroll-git-unwrapped for master),
        # rebuilt with scroll-no-focus-pan.patch: clicking a floating window only focuses
        # it, the canvas never pans to show it. Wrapped the way the flake wraps it.
        package = pkgs.sway.override {
          sway-unwrapped =
            inputs.scroll-flake.packages.${pkgs.stdenv.hostPlatform.system}.scroll-stable-unwrapped.overrideAttrs
              (old: {
                patches = (old.patches or [ ]) ++ [ ./scroll-no-focus-pan.patch ];
              });
        };

        extraSessionCommands = ''
          export QT_QPA_PLATFORM="wayland;xcb"
          export GDK_BACKEND="wayland,x11"
          export SDL_VIDEODRIVER=wayland
          export CLUTTER_BACKEND=wayland

          export XDG_CURRENT_DESKTOP=scroll
          export XDG_SESSION_TYPE=wayland
          export XDG_SESSION_DESKTOP=scroll

          export ELECTRON_OZONE_PLATFORM_HINT=wayland
        '';
      };

      # The wrapper only starts its own dbus-run-session when no session bus exists, so
      # under uwsm it joins the systemd user session. Start it with the full path
      # (`uwsm start -F scroll`): the plain scroll.desktop has `Exec=scroll`, which uwsm rejects.
      programs.uwsm.waylandCompositors.scroll = {
        prettyName = "Scroll";
        comment = "Scroll compositor managed by UWSM";
        binPath = "/run/current-system/sw/bin/scroll";
      };

      # Screen sharing (xdg-desktop-portal-wlr, ScreenCast in scroll-portals.conf) asks which
      # monitor to share with a menu, looked up by name on the service's own PATH, which has
      # none of them: without this every share fails with "no output found". Fuzzel, by path.
      xdg.portal.wlr.settings.screencast = {
        chooser_type = "dmenu";
        chooser_cmd = "${pkgs.fuzzel}/bin/fuzzel --dmenu --prompt 'share: '";
      };
    };
}
