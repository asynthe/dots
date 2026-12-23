{ lib, ... }:
let
  defaults = {
    admin = false;
    passwordKey = null;
    groups = [ ];
    keys = [ ];
    uid = null;
    shell = null; # null: the system default, bash
  };

  people = lib.mapAttrs (_: person: defaults // person) (import ../../../auth.nix);
in
{
  flake.modules.nixos.core =
    { config, lib, ... }:
    {
      options.sys = {
        people = lib.mkOption {
          type = lib.types.attrsOf lib.types.attrs;
          readOnly = true;
          default = people;
          description = "The accounts in auth.nix, with defaults filled in";
        };

        admins = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          readOnly = true;
          default = lib.attrNames (lib.filterAttrs (_: person: person.admin) people);
          description = "Accounts in wheel, from auth.nix. Aspects add their groups to these.";
        };

        user = lib.mkOption {
          type = lib.types.str;
          default = lib.head config.sys.admins;
          description = "The seat: which account in auth.nix this machine logs in automatically";
        };

        flake = lib.mkOption {
          type = lib.types.str;
          default = "/home/${config.sys.user}/git/dots";
          description = "Path to this flake, used by nh";
        };

        adminGroups = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Extra groups every admin in auth.nix joins; aspects append to it";
        };

        cudaCache = lib.mkEnableOption "the nixos-cuda binary cache; modules building CUDA packages turn it on";

        gpu = {
          nvidia = lib.mkOption {
            type = lib.types.bool;
            default = lib.elem "nvidia" config.services.xserver.videoDrivers;
            defaultText = lib.literalExpression ''lib.elem "nvidia" config.services.xserver.videoDrivers'';
            description = "Whether the nvidia driver is in use; CUDA apps pick CUDA builds and the nixos-cuda cache from it";
          };
          intelBusId = lib.mkOption {
            type = lib.types.str;
            default = "";
            description = "PCI bus ID of the Intel iGPU (e.g. PCI:0:2:0)";
          };
          nvidiaBusId = lib.mkOption {
            type = lib.types.str;
            default = "";
            description = "PCI bus ID of the NVIDIA GPU (e.g. PCI:1:0:0)";
          };
        };

        impermanence.folder = lib.mkOption {
          type = lib.types.str;
          default = "/persist";
          description = "Path to the persistent storage mountpoint";
        };

        persist = {
          directories = lib.mkOption {
            type = with lib.types; listOf (either str attrs);
            default = [ ];
            description = "Directories kept across reboots; ignored unless the impermanence aspect is imported";
          };
          files = lib.mkOption {
            type = with lib.types; listOf (either str attrs);
            default = [ ];
            description = "Files kept across reboots; ignored unless the impermanence aspect is imported";
          };
        };
      };

      config = {
        nixpkgs.config = {
          allowUnfree = true;
          android_sdk.accept_license = true;
        };

        nix.settings.experimental-features = [
          "nix-command"
          "flakes"
        ];
        nix.settings.warn-dirty = false;
        # Official cache always first; extra caches go after it.
        nix.settings.substituters = lib.mkMerge [
          (lib.mkBefore [ "https://cache.nixos.org/" ])
          # CUDA builds aren't on cache.nixos.org; set by CUDA apps (screenrecord, ollama).
          (lib.mkIf config.sys.cudaCache [ "https://cache.nixos-cuda.org" ])
        ];
        nix.settings.trusted-public-keys = lib.mkIf config.sys.cudaCache [
          "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
        ];
        nix.settings.trusted-users = config.sys.admins;

        i18n.defaultLocale = "en_US.UTF-8";
        services.fstrim.enable = true;

        programs.zsh.enable = true;
        environment.localBinInPath = true;
        sys.adminGroups = [
          "audio"
          "networkmanager"
        ];

        security.sudo.extraConfig = ''
          # Ask for password every 2 hours
          Defaults timestamp_timeout=120
          # rollback results in sudo lectures after each reboot
          Defaults lecture = never
        '';
      };
    };
}
