{ config, ... }:
{
  flake.modules.nixos.host-p1 = { pkgs, ... }: {
    imports = with config.flake.modules.nixos; [
      p1-hardware
      p1-disko

      profile-base
      profile-desktop
      profile-dev
      profile-ai
      profile-gaming
      profile-emulation
      profile-security
      profile-media

      impermanence
      laptop
      power-profile-ac
      zram
      audio
      bluetooth
      colord
      controller
      android
      hhkb
      copilot-key
      intel-gpu
      nvidia-prime
      firmware
      fingerprint
      tpm
      secure-boot
      aarch64-emulation

      tailscale
      mullvad
      mullvad-tailscale
      #syncthing # unused; re-enable the aspect to sync again
      lan-port # `lan-port run 3000 -- ...`: audioland's port, open only while it runs
      share
    ];

    networking.hostName = "p1";
    system.nixos.label = "p1";
    system.name = "p1";
    system.stateVersion = "25.05";
    time.timeZone = "America/Santiago";

    sys.user = "meow";

    sys.share.mounts = {
      "/home/shared/anime" = "/home/meow/archive/media/anime";
      "/home/shared/arcade" = "/home/meow/archive/arcade";
      "/home/shared/book" = "/home/meow/archive/media/book";
      # Read-only: Wine/Proton prefixes live here (archive/games/<Game>/prefix), and a
      # writable share would let `shared` swap an .exe this account runs.
      "/home/shared/games" = {
        source = "/home/meow/archive/games";
        writable = false;
      };
      "/home/shared/movies" = "/home/meow/archive/media/movies";
      "/home/shared/music" = "/home/meow/archive/media/music";
      "/home/shared/roms" = "/home/meow/archive/roms";
      "/home/shared/series" = "/home/meow/archive/media/series";
      "/home/shared/youtube" = "/home/meow/archive/media/youtube";
    };

    # The archive is 1.4 TB, mostly media: not worth a daily rescan; new files are caught on
    # access in ~/downloads. games/ stays scanned: Wine/Proton prefixes live there.
    sys.clamav.exclude = [
      "^/home/meow/archive/(arcade|knowledge|media|monero|music|pics_camera|roms|vn|wallpaper)/"
      "^/home/meow/archive/[^/]*$"
    ];

    # wazuh-syslog aspect parked (profile-security.nix); re-enable both together.
    # sys.wazuh.syslogTarget = "192.168.1.142";

    # Discord voice/video straight out, not through Mullvad.
    sys.mullvad.exclude = [ pkgs.vesktop ];
    # No traffic while the tunnel is down, so a dropped VPN can't leak. To use Tailscale
    # without Mullvad, or log in to a captive portal: `mullvad lockdown-mode set off`
    # (back on at the next daemon start or `mullvad lockdown-mode set on`).
    sys.mullvad.lockdown = true;

    # Hermes Desktop (Electron): the Copilot key's scratchpad (scripts/hypr/copilot-key.sh).
    sys.hermes.desktop = true;

    # Quiet over fast on AC; games switch to performance on their own (sys.power.gaming).
    sys.power.ac = "balanced";
    sys.power.gaming.processes = [
      "retroarch"
      "dolphin-emu"
      "Cemu"
      "cemu"
      "azahar"
      "ppsspp"
      "pcsx2-qt"
      "eden"
      "Ryujinx"
      "xenia_canary"
      "uzdoom"
      "stepmania"
    ];

    sys.gpu.intelBusId = "PCI:0:2:0";
    sys.gpu.nvidiaBusId = "PCI:1:0:0";

    boot.kernelPackages = pkgs.linuxPackages_latest;
    boot.supportedFilesystems = [
      "btrfs"
      "vfat"
    ];
    boot.kernelParams = [
      "i915.enable_psr=0"
      "video=DP-1:d"
    ];
  };
}
