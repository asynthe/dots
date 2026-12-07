# Everyday RE/CLI tools, always installed. The heavy kit (ghidra, jadx, imhex, frida, pwn tooling)
# lives in devShells.re-extra (nix/shells).
_: {
  flake.modules.nixos.reverse-engineering =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        radare2

        binwalk
        checksec
        hexyl
        upx
        yara

        ltrace
        strace
      ];
    };
}
