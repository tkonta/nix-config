# 自宅用（tkontaMacBookAir）固有の設定。共通設定は common.nix を参照。
{ ... }:
{
  # Dock設定
  # App Exposéを有効にする（マルチタッチジェスチャーで利用可能に）
  # system.defaults.dock.showAppExposeGestureEnabled = true;

  # homebrewの設定
  homebrew = {
    onActivation = {
      upgrade = true;         # `brew upgrade`を実行
    };
    brews = [
      "cpanminus"
      "openjdk"
      "node"
    ];
    casks = [
      "google-chrome"
      "slack"
      "discord"
      "qfinder-pro"
      "keka"
      "brave-browser"
      "elgato-camera-hub"
      "obs"
      "hammerspoon"
      "chatgpt"
      "codex"
      "clamxav"
    ];

    # AppStore
    masApps = {
      LINE = 539883307;
      "まるごと英和検索for英辞郎" = 919856506;
      "MARKETSPEED" = 946680495;
    };
  };
}
