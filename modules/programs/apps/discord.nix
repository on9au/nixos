{
  lib,
  pkgs,
  ...
}: let
  # Vencord built in; its installer can't patch a store path.
  discord = pkgs.discord.override {
    withVencord = true;
    withTTS = true;
  };
in {
  environment.systemPackages = [
    # TEMP(nixpkgs#596428): Discord 1.0.171's host only loads the bundled
    # modules when build_info.json sets disableUpdater and localModulesRoot;
    # without them it dies with "Cannot find module 'discord_desktop_core'".
    (assert lib.assertMsg (!lib.hasInfix "localModulesRoot" (discord.unwrappedDiscord.postInstall or ""))
      "TEMP: nixpkgs sets localModulesRoot for discord now; drop the build_info.json override in programs/apps/discord.nix";
        discord.override {
          unwrappedDiscord = discord.unwrappedDiscord.overrideAttrs (old: {
            nativeBuildInputs = old.nativeBuildInputs ++ [pkgs.jq];
            postInstall =
              (old.postInstall or "")
              + ''
                for app in $out/opt/*/; do
                  jq --arg root "''${app}modules" '. + { disableUpdater: true, localModulesRoot: $root }' \
                    "$app/resources/build_info.json" > build_info.json
                  install -m444 build_info.json "$app/resources/build_info.json"
                done
              '';
          });
        })
  ];
}
