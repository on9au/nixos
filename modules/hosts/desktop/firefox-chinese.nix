{lib, ...}: {
  programs.firefox = {
    languagePacks = ["zh-CN"];

    # Zhongwen: hover over a word for its pinyin and meaning.
    policies.ExtensionSettings."{dedb3663-6f13-4c6c-bf0f-5bd111cb2c79}" = {
      installation_mode = "normal_installed";
      install_url = "https://addons.mozilla.org/firefox/downloads/latest/zhongwen/latest.xpi";
    };

    profiles.default.settings = {
      "intl.accept_languages" = lib.mkForce "zh-CN, zh, en-AU, en";
      "intl.locale.requested" = "zh-CN,en-US";
    };
  };
}
