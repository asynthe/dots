_: {
  flake.modules.nixos.vscodium =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        (vscode-with-extensions.override {
          vscode = vscodium;
          vscodeExtensions = with vscode-extensions; [
            anthropic.claude-code
            asvetliakov.vscode-neovim
            charliermarsh.ruff
            detachhead.basedpyright
            enkia.tokyo-night
            jnoortheen.nix-ide
            mechatroner.rainbow-csv
            mkhl.direnv
            ms-azuretools.vscode-docker
            ms-python.debugpy
            ms-python.python
            ms-vscode-remote.remote-ssh
            shd101wyy.markdown-preview-enhanced
            yzhang.markdown-all-in-one
            zhuangtongfa.material-theme
          ];
        })
      ];
    };
}
