{pkgs, ...}: {
  home.packages = with pkgs; [
    # `luau` and `luau-analyze` for Luau outside a project.
    # TEMP(nixpkgs#603281): luau's golden tests crash (SIGTRAP) in analysis/classes/private_* on
    # aarch64-darwin, and Hydra has no build of it to fetch.
    (
      if stdenv.hostPlatform.isDarwin
      then luau.overrideAttrs {doCheck = false;}
      else luau
    )
    luau-lsp # language server; the nvim side is plugins/luau.lua
    rojo # syncs the source tree into Studio, and writes sourcemap.json
    selene # linter
  ];
}
