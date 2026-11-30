nix のインストール
```sh
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix |  sh -s -- install
```

nix-darwinのインストール
```sh
nix profile add github:LnL7/nix-darwin
```

homebrewのインストール
```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

ユーザー名は以下の反映コマンドで `DARWIN_USER` に渡すため、設定ファイルに記載する必要はありません。
`DARWIN_HOST` の設定は不要です。

`darwin-rebuild` が現在のホスト名から、以下の設定を自動で選択します。

| ホスト名 (`hostname -s`) | 設定ファイル |
| --- | --- |
| `tkontaMacBookAir` | `configuration.home.nix` |
| `FONP00191` | `configuration.office.nix` |

ホスト名との対応は `flake.nix` の `hostConfigurations` で管理します。
未登録のホスト名では設定が見つからずエラーになります。

設定反映

新方式への移行時に `/run/current-system/sw/bin/darwin-rebuild` がまだ存在しないPCでは、
新方式の `darwin-rebuild` がユーザープロファイルにインストールされていれば、初回だけ次を実行します。

```sh
sudo -H DARWIN_USER="$(whoami)" "$HOME/.nix-profile/bin/darwin-rebuild" switch --flake . --impure
```

反映後、次のコマンドでシステム側に配置されたことを確認してください。

```sh
ls -l /run/current-system/sw/bin/darwin-rebuild
```

この初回手順は各PCで一度だけです。配置を確認した後は、自宅・会社とも以下の共通コマンドを使います。

```sh
sudo -H DARWIN_USER="$(whoami)" /run/current-system/sw/bin/darwin-rebuild switch --flake . --impure
```

ユーザー名を環境変数から取得するため、`--impure` が必要です。
普段のユーザーのターミナルから実行してください。`$(whoami)` は sudo の実行前に評価されます。
システムへの反映には root 権限が必要ですが、Homebrew や Home Manager の適用対象はこのユーザーです。
移行後の nix-darwin を確実に使うため、コマンドは `/run/current-system/sw/bin/darwin-rebuild` を指定しています。

パッケージのアップグレード
```sh
nix flake update
sudo -H DARWIN_USER="$(whoami)" /run/current-system/sw/bin/darwin-rebuild switch --flake . --impure
```

別のPCへ同じ構成を反映する場合は、検証済みの `flake.nix` と `flake.lock` を取り込み、設定反映コマンドだけを実行します。
そのPCで改めて `nix flake update` を実行する必要はありません。
`result-darwin` はローカルのビルド結果へのリンクなので、コミットには含めません。

clear cache
```sh
nix store gc
```

uninstall
```sh
darwin-uninstaller
/nix/nix-installer uninstall
```


## トラブルシューティング

一部のソフトウェアがAppleの検証によりオープンできない場合は手動でインストールを行う

```sh
brew uninstall alacritty
brew install --cask alacritty --no-quarantine
```

### 再起動後に `/run/current-system` が見つからない

nix-darwin は起動時に `org.nixos.activate-system` でこのリンクを作ります。
まず永続システムプロファイル、起動サービス、Nix デーモンへの接続を確認します。

```sh
ls -ld /run /run/current-system /nix/var/nix/profiles/system
launchctl print system/org.nixos.activate-system
/nix/var/nix/profiles/default/bin/nix store info --store daemon
```

システムプロファイルが有効で、サービスが未登録の場合は、インストール済みの
plist が現行世代のものと一致することを確認してから登録します。

```sh
plist=/Library/LaunchDaemons/org.nixos.activate-system.plist
current_plist="/nix/var/nix/profiles/system$plist"
cmp "$plist" "$current_plist" &&
  plutil -lint "$plist" &&
  sudo cp -p "$plist" "$plist.backup.$(date +%Y%m%d-%H%M%S)" &&
  sudo launchctl bootstrap system "$plist"
```

再起動後、`launchctl print system/org.nixos.activate-system` の終了コードと
`/run/current-system/sw/bin/darwin-rebuild` の存在を確認します。
`RunAtLoad` のサービスなので、正常終了後は常駐しません。
サービスが未登録のままの場合や終了コードが 0 以外の場合は、起動ログを確認します。

```sh
sudo log show --last 1h --style compact \
  --predicate '(process == "launchd" OR process == "backgroundtaskmanagementd") AND eventMessage CONTAINS "org.nixos.activate-system"'
```

ログに `disallowed` が出る場合は、macOS の「システム設定」→「一般」→
「ログイン項目と機能拡張」のバックグラウンド項目を確認します。
`/Library/LaunchDaemons/org.nixos.activate-system.plist` に対応する項目を許可します。
実行ファイル名の `sh` と表示されることがあるため、同名の項目がある場合は
詳細で plist のパスを確認してください。許可した後に再起動し、リンクの復元を確認します。

### ビルドが `post-build` で止まる

依存関係の更新前に、別のターミナルから Nix デーモンとフックの状態を確認します。
古い Determinate Systems の構成では、`post-build-hook.sh` が
`intake.pipe` への書き込み時に読み手を待つことがあります。

```sh
nix config show | grep '^post-build-hook'
launchctl print system/systems.determinate.nix-daemon
sudo lsof -nP /nix/var/determinate/intake.pipe
```

この MacBook Air では、フックを空にする設定をそのコマンドに渡して
`switch` を再実行したところ、設定反映まで完了しました。
通常の反映が `post-build` で止まったときに使う一時的な手順です。

```sh
sudo -H DARWIN_USER="$(whoami)" NIX_CONFIG="post-build-hook =" \
  "$HOME/.nix-profile/bin/darwin-rebuild" switch --flake . --impure
```

停止したビルドを中断し、ほかの Nix ビルドが実行中でないことを確認してから、
必要に応じて `sudo launchctl kickstart -k system/systems.determinate.nix-daemon`
で起動し直します。設定を反映する前に、固定済みの入力でビルドだけを確認できます。

```sh
DARWIN_USER="$(whoami)" nix build --no-link --print-out-paths \
  --impure --no-update-lock-file ".#darwinConfigurations.$(hostname -s).system"
```

[Determinate Systems は 2025 年 3 月に旧フックの使用を終了](https://github.com/DeterminateSystems/nix-installer/issues/1479)しています。
旧フックで停止が再発する場合は、`nix --version` で配布元を確認し、
[`nix (Nix)` と表示される環境向けの公式移行手順](https://docs.determinate.systems/guides/migrating-from-upstream-nix/)
を参照してください。
