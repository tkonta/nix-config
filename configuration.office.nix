# 会社用（FONP00191）固有の設定。共通設定は common.nix を参照。
{ pkgs, ... }:
{
  # システムにインストールするパッケージ
  environment.systemPackages = with pkgs; [
    gh
    mise
  ];

  # zshの設定
  programs.zsh.interactiveShellInit = ''
    # Homebrew の libpq は keg-only のため、対話シェルの PATH に追加する。
    export PATH="/opt/homebrew/opt/libpq/bin:$PATH"
    eval "$("${pkgs.mise}/bin/mise" activate zsh)"
  '';

  # Dock設定
  # App Exposéを有効にする（マルチタッチジェスチャーで利用可能に）
  system.defaults.dock.showAppExposeGestureEnabled = true;

  # homebrewの設定
  homebrew = {
    onActivation = {
      upgrade = false;         # `brew upgrade`を実行
    };
    brews = [
      "libpq"
      "awscli"
      "fzf"
    ];
    casks = [
#      "google-chrome"
#      "slack"
      "claude-code"
      "dbeaver-community"
      "orbstack"
      "session-manager-plugin"
    ];

    # AppStore
    masApps = {
#      "まるごと英和検索for英辞郎" = 919856506;
    };
  };
}
