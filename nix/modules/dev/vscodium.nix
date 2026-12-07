_: {
  flake.modules.nixos.vscodium =
    { pkgs, ... }:
    let
      # Extensions that are not in nixpkgs' `vscode-extensions`, packaged from
      # open-vsx. Bump the version and re-hash the .vsix when updating:
      #   nix store prefetch-file --hash-type sha256 \
      #     https://open-vsx.org/api/<pub>/<name>/<ver>/file/<pub>.<name>-<ver>.vsix
      openVsx =
        publisher: name: version: hash:
        pkgs.vscode-utils.buildVscodeMarketplaceExtension {
          mktplcRef = {
            inherit
              publisher
              name
              version
              ;
          };
          vsix = pkgs.fetchurl {
            url = "https://open-vsx.org/api/${publisher}/${name}/${version}/file/${publisher}.${name}-${version}.vsix";
            inherit hash;
          };
        };
    in
    {
      environment.systemPackages = with pkgs; [
        (vscode-with-extensions.override {
          # SDR, like Hermes Desktop (scripts/hypr/copilot-key.sh): without Wayland colour
          # management Chromium can't ask for HDR, so fullscreening Codium no longer makes
          # render.cm_auto_hdr switch the monitor's mode (which blanks it for a moment).
          vscode = vscodium.override {
            commandLineArgs = "--disable-features=WaylandWpColorManagerV1 --force-color-profile=srgb";
          };
          vscodeExtensions =
            (with vscode-extensions; [
              angular.ng-template
              anthropic.claude-code
              asvetliakov.vscode-neovim
              charliermarsh.ruff
              detachhead.basedpyright
              enkia.tokyo-night
              esbenp.prettier-vscode
              firsttris.vscode-jest-runner
              jnoortheen.nix-ide
              johnpapa.vscode-peacock
              mechatroner.rainbow-csv
              mkhl.direnv
              ms-azuretools.vscode-docker
              ms-python.debugpy
              ms-python.python
              ms-vscode-remote.remote-ssh
              shd101wyy.markdown-preview-enhanced
              stylelint.vscode-stylelint
              tomoki1207.pdf
              yzhang.markdown-all-in-one
              zhuangtongfa.material-theme
            ])
            ++ [
              (openVsx "imgildev" "vscode-auto-barrel" "1.23.1"
                "sha256-mhenYaoFnMwNGRawD2upNs1rAR5IaToAm0/R+LYeyfY="
              )
              (openVsx "ms-playwright" "playwright" "1.1.19"
                "sha256-I/o9mpdZaTWhPrxUYXKiYs+hbrlfTDzg2BpBU856UM4="
              )
              (openVsx "nrwl" "angular-console" "18.103.3" "sha256-c5H9qucz0UgEh7jW2zhQJ9gtHSFw7Aat1F5iVLLAeVY=")
            ];
        })
      ];
    };
}
