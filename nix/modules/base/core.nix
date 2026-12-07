{ inputs, ... }:
{
  flake.modules.nixos.core = { config, lib, ... }: {
    imports = [ inputs.impermanence.nixosModules.impermanence ];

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
}
