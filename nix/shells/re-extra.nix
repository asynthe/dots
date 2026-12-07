# Heavy RE kit, on demand: `nix develop ~/git/dots#re-extra`.
# Out of the system closure (ghidra + jadx alone are ~4 GiB). Everyday tools (radare2, binwalk,
# yara, ...) are in the system: nix/modules/security/reverse-engineering.nix.
_: {
  perSystem =
    { pkgs, ... }:
    {
      devShells.re-extra = pkgs.mkShell {
        packages = with pkgs; [
          ghidra
          imhex
          detect-it-easy

          capa
          flare-floss

          gef
          rr
          frida-tools

          one_gadget
          pwntools
          ropgadget

          apktool
          jadx
        ];
      };
    };
}
