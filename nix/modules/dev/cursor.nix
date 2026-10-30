_: {
  flake.modules.nixos.cursor =
    { pkgs, ... }:
    {
      # Extensions come from the store, so the in-app marketplace can't install or update them.
      environment.systemPackages = [
        (pkgs.vscode-with-extensions.override {
          vscode = pkgs.code-cursor;
          vscodeExtensions = with pkgs.vscode-extensions; [
            anthropic.claude-code
            asvetliakov.vscode-neovim
            editorconfig.editorconfig
            usernamehw.errorlens

            ms-python.python
            ms-python.debugpy
            charliermarsh.ruff
            detachhead.basedpyright

            mkhl.direnv
            jnoortheen.nix-ide
            tamasfe.even-better-toml
            redhat.vscode-yaml

            ms-azuretools.vscode-docker
            humao.rest-client

            zhuangtongfa.material-theme
          ];
        })
      ];
    };
}
