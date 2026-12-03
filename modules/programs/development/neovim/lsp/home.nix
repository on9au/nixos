{
  lib,
  pkgs,
  ...
}: let
  doJailbreak = pkgs.haskell.lib.compose.doJailbreak;
  # TEMP(nixpkgs#596044): language-docker and spdx reject the time and
  # Cabal-syntax bundled with GHC 9.12, so hadolint fails to build.
  hadolint = assert lib.assertMsg (pkgs.haskellPackages.language-docker.drvPath != (doJailbreak pkgs.haskellPackages.language-docker).drvPath)
  "TEMP: nixpkgs jailbreaks language-docker now; drop the hadolint override in programs/development/neovim/lsp/home.nix";
    pkgs.haskell.lib.compose.justStaticExecutables
    (pkgs.haskellPackages.override {
      overrides = _: super: {
        language-docker = doJailbreak super.language-docker;
        spdx = doJailbreak super.spdx;
      };
    }).hadolint;
in {
  # Everything the LazyVim extras expect on PATH; Mason is disabled.
  home.packages = with pkgs; [
    alejandra
    bash-language-server
    clang-tools # clangd
    csharpier
    docker-compose-language-service
    dockerfile-language-server
    fantomas
    fsautocomplete
    google-java-format
    hadolint
    jdt-language-server
    lua-language-server
    markdown-toc
    markdownlint-cli2
    marksman
    maven # mvn, for the <leader>jt/jT test keymaps in plugins/java.lua
    netcoredbg
    nil
    omnisharp-roslyn
    pyright
    ruff
    rust-analyzer
    shellcheck
    shfmt
    sqlfluff
    statix
    stylua
    taplo
    vscode-langservers-extracted # jsonls
    vtsls
    yaml-language-server
  ];
}
