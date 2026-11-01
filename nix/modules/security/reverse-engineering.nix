_: {
  flake.modules.nixos.reverse-engineering = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      ghidra
      imhex
      radare2

      binwalk
      capa
      checksec
      detect-it-easy
      flare-floss
      hexyl
      upx
      yara

      gef
      ltrace
      rr
      strace
      frida-tools

      one_gadget
      pwntools
      ropgadget

      apktool
      jadx
    ];
  };
}
