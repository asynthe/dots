_: {
  # Runs prebuilt Linux binaries (npm/pip/uv/Mason downloads: workerd, esbuild, swc, sass, wheels, Playwright)
  # without patchelf or LD_LIBRARY_PATH shims.
  flake.modules.nixos.nix-ld = { pkgs, ... }: {
    programs.nix-ld = {
      enable = true;
      libraries = with pkgs; [
        # C/C++ runtime and the common native deps of wheels and Node addons
        stdenv.cc.cc.lib
        zlib
        zstd
        bzip2
        xz
        openssl
        curl
        libffi
        icu
        util-linux # libuuid
        krb5
        libsecret
        sqlite
        expat
        cairo
        glib

        # Headless browsers (Playwright, Puppeteer, Cypress' Electron)
        nss
        nspr
        dbus
        atk
        at-spi2-atk
        at-spi2-core
        cups
        libdrm
        libgbm
        mesa
        libglvnd
        libxkbcommon
        pango
        gtk3
        alsa-lib
        freetype
        fontconfig
        libx11
        libxcb
        libxcomposite
        libxdamage
        libxext
        libxfixes
        libxrandr
        libxi
        libxtst
        libxshmfence
      ];
    };
  };
}
