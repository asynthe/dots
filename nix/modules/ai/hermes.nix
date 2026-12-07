{ inputs, ... }:
{
  flake.modules.nixos.hermes =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [ inputs.hermes-agent.nixosModules.default ];

      options.sys.hermes = {
        model = lib.mkOption {
          type = lib.types.str;
          default = "claude-sonnet-5";
          description = "Default model id (provider comes from config.yaml's model.provider)";
        };

        env = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          # Signal lives on the personal-profile gateway; adding SIGNAL_ACCOUNT /
          # SIGNAL_ALLOWED_USERS / SIGNAL_HOME_CHANNEL here (with signal = true)
          # would make the system service answer on the same number too.
          default = {
            CLAUDE_CODE_OAUTH_TOKEN = "hermes/CLAUDE_CODE_OAUTH_TOKEN";
          };
          description = "Env vars mapped to their sops key paths; `{}` defers auth to `hermes auth`";
        };

        signal = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run a signal-cli HTTP daemon on 127.0.0.1:8080 for the system service's Signal gateway";
        };

        dashboard = lib.mkEnableOption "the browser admin panel and /api sockets";

        bind = lib.mkOption {
          type = lib.types.str;
          default = "127.0.0.1";
          description = "Address the dashboard binds to; anything but loopback turns on its auth gate";
        };

        waitForHost = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Poll until `bind` resolves before binding, for names that appear late (tailscale)";
        };

        desktop = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Install the Electron desktop app, sharing the CLI's HERMES_HOME";
        };
      };

      config =
        let
          env = config.sys.hermes.env;
          hasEnv = env != { };
          # Personal profile; lives on the /home subvolume, which the rollback never wipes.
          personalHome = "${config.users.users.${config.sys.user}.home}/.local/share/hermes";
        in
        {
          sops.secrets = lib.mapAttrs' (name: key: lib.nameValuePair "hermes-${name}" { inherit key; }) env;

          sops.templates = lib.mkIf hasEnv {
            hermes-env.content = lib.concatStringsSep "\n" (
              lib.mapAttrsToList (name: _: "${name}=${config.sops.placeholder."hermes-${name}"}") env
            );
          };

          services.hermes-agent = {
            enable = true;
            addToSystemPackages = true;
            environmentFiles = lib.optional hasEnv config.sops.templates.hermes-env.path;

            settings.model.default = config.sys.hermes.model;

            environment = lib.mkIf config.sys.hermes.signal {
              SIGNAL_HTTP_URL = "http://127.0.0.1:8080";
            };

            backend.mode = if config.sys.hermes.dashboard then "dashboard" else "none";
            backend.host = config.sys.hermes.bind;
            backend.waitFor = lib.mkIf config.sys.hermes.waitForHost "hostname";

            # hermes-proton plugin deps: nixpkgs' pgpy (0.6.0) is older than the
            # >=0.6.1rc1 the plugin pins, so this packages the PyPI PGPy13 fork instead.
            extraPythonPackages = with config.services.hermes-agent.package.python.pkgs; [
              bcrypt
              (buildPythonPackage rec {
                pname = "pgpy13";
                version = "0.6.1rc1";
                format = "wheel";
                src = fetchPypi {
                  inherit pname version format;
                  python = "py3";
                  dist = "py3";
                  sha256 = "sha256-yNbPPeoMwjNz/xxO15pqS/OSFr9UlwuufMplYAPRqk8=";
                };
                # cryptography/pyasn1 are not propagated: both already ship in the
                # hermes sealed venv, and extraPythonPackages' collision checker
                # refuses a build that reintroduces one as a plugin dependency.
                # nativeCheckInputs only puts them on PYTHONPATH for this
                # derivation's own build-time import check, not for consumers.
                nativeCheckInputs = [
                  cryptography
                  pyasn1
                ];
                doCheck = true;
                pythonImportsCheck = [ "pgpy" ];
              })
            ];
          };

          # First run needs linking to the phone (notes: hermes.md).
          systemd.services.signal-cli = lib.mkIf config.sys.hermes.signal {
            description = "signal-cli HTTP daemon for Hermes";
            wantedBy = [ "multi-user.target" ];
            before = [ "hermes-agent.service" ];
            after = [ "network-online.target" ];
            wants = [ "network-online.target" ];
            serviceConfig = {
              User = "hermes";
              Group = "hermes";
              ExecStart = "${pkgs.signal-cli}/bin/signal-cli --config /var/lib/hermes/signal-cli daemon --http 127.0.0.1:8080 --receive-mode on-connection";
              Restart = "on-failure";
              RestartSec = 10;
            };
          };
          # Personal-profile gateway (~/.local/share/hermes, own signal-cli on :8081).
          # Declared here because `hermes gateway install` pins a /nix/store path that
          # GC deletes, and on a Nix install it can't even run (writes into the store).
          # Same name as the old generated unit so `hermes gateway status/restart` find it.
          # /run/current-system keeps it on the current build across rebuilds.
          systemd.user.services.hermes-gateway-4d740e4f =
            let
              home = personalHome;
            in
            {
              description = "Hermes Agent Gateway - Messaging Platform Integration";
              wantedBy = [ "default.target" ];
              unitConfig = {
                ConditionUser = config.sys.user;
                StartLimitIntervalSec = 0;
              };
              environment = {
                HERMES_HOME = home;
                HERMES_SUPERVISED_CHILD = "1";
              };
              path = [ "/run/current-system/sw" ];
              serviceConfig = {
                Type = "simple";
                ExecStart = "/run/current-system/sw/bin/hermes gateway run";
                WorkingDirectory = home;
                Restart = "always";
                RestartSec = 5;
                RestartForceExitStatus = 75;
                SuccessExitStatus = 75;
                RestartPreventExitStatus = 78;
                KillMode = "mixed";
                ExecReload = "/run/current-system/sw/bin/kill -USR1 $MAINPID";
                TimeoutStopSec = 70;
                UMask = "0077";
              };
            };

          # A launcher reads no shell profile, so the desktop app gets the CLI's HERMES_HOME (.zshenv) baked in.
          # signal-cli unconditionally: the personal profile's hermes-signal-cli user
          # unit (:8081) runs it from /run/current-system/sw.
          environment.systemPackages = [
            pkgs.signal-cli
          ]
          ++ lib.optional config.sys.hermes.desktop (
            inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.desktop.override {
              extraEnv.HERMES_HOME = personalHome;
            }
          );

          # addToSystemPackages exports HERMES_HOME=/var/lib/hermes/.hermes system-wide
          # (/etc/set-environment), whose .env this user can't read, so any shell that
          # skips .zshenv crashed the CLI. The services set their own HERMES_HOME.
          environment.variables.HERMES_HOME = lib.mkForce personalHome;

          sys.adminGroups = [ "hermes" ];

          sys.persist.directories = [
            {
              directory = "/var/lib/hermes";
              user = "hermes";
              group = "hermes";
              mode = "2770";
            }
          ];
        };
    };
}
