# Chromium Codespace over noVNC

GitHub Codespaces上で、Xvfbの仮想ディスプレイにChromiumを起動し、noVNC（WebSocket経由）でブラウザ画面を表示するための最小構成です。

## 構成

- `mcr.microsoft.com/devcontainers/base:ubuntu` をベースにしたDev Container
- Chromiumエンジン互換のGoogle Chrome Stable、Xvfb、Openbox、x11vnc、noVNC、websockify
- Chromium起動時に自動実行される `postStartCommand`
- noVNCは `0.0.0.0:6080` で待ち受けますが、Codespaces側ではPrivate転送を前提にします
- VNC (`5900`) は `-localhost` でコンテナ内localhostに限定し、Codespacesへ転送しません

## Codespaceの作成

1. GitHubで本リポジトリを開き、**Code** → **Codespaces** → **Create codespace on main** を選びます。
2. 初回はDockerfileのビルドとパッケージインストールに時間がかかります。ChromiumのGUI利用には、少なくとも2 CPU / 4 GB RAM程度を推奨します。
3. Dev Containerの作成完了後、`postStartCommand` がChromiumとnoVNCを起動します。

## Chromiumの使い方

Codespace内のターミナルで状態を確認できます。

```bash
status-chromium.sh
```

手動で再起動・停止する場合は次のコマンドを使います。

```bash
start-chromium.sh
stop-chromium.sh
```

Chromiumのプロファイルは `~/.chromium-codespace` に保存されます。画面の向こう側のChromiumは、通常のChromiumと同じようにnoVNCから操作できます。

## noVNCへのアクセス

1. Codespaceの **Ports** パネルで `6080`（`Chromium noVNC (Private)`）を確認します。
2. 転送のVisibilityが **Private** であることを確認してください。公開設定（Public）には変更しないでください。
3. 6080の地球アイコンまたはURLを開きます。GitHub認証が求められた場合は、Codespace所有者のアカウントで認証します。
4. noVNC画面で **Connect** を押します。VNCパスワードは設定していませんが、VNC自体はlocalhost限定、外部アクセスはGitHubのPrivateポート認証で保護されます。

`5900` は `forwardPorts` に含めていないため、意図的に外部公開しません。noVNC自体にアプリケーションパスワードを設定する構成ではないため、Private転送をPublicへ変更しないことが重要です。

## 停止方法

Codespace内でGUIだけを止める場合:

```bash
stop-chromium.sh
```

Codespaceの計算リソースも止める場合は、Codespaceメニューの **Stop Codespace** を使うか、後述のGitHub Actionsを使います。停止してもCodespaceは削除されません。

## GitHub Actionsからの操作

`.github/workflows/codespace-control.yml` は `workflow_dispatch` で既存Codespaceの `START` / `STOP` / `STATUS` を実行します。削除APIは実装していません。

### 必要なSecret

リポジトリの **Settings** → **Secrets and variables** → **Actions** に、次のSecretを登録してください。

- `CODESPACES_TOKEN`: Codespaces操作用トークン

推奨は対象ユーザー・対象リポジトリに限定したFine-grained personal access tokenです。Codespaces関連のリポジトリ権限で、ライフサイクル操作に必要な **Codespaces lifecycle admin: Read and write** を付与してください。Classic tokenを使う場合はGitHub公式ドキュメントの `codespace` スコープを確認し、より広い権限を避けてください。トークンはソースコードやworkflowの平文に書かず、Secretにだけ保存します。

### 実行方法

1. Actionsタブで **Control existing Codespace** を選びます。
2. **Run workflow** を押します。
3. `action` で `START`、`STOP`、`STATUS` のいずれかを選びます。
4. `codespace_name` に既存Codespaceの名前を入力します。名前はCodespaces一覧または `gh codespace list` で確認できます。

APIは `GET /user/codespaces/{name}`、`POST /user/codespaces/{name}/start`、`POST /user/codespaces/{name}/stop` のみを使用します。Codespaceの削除や新規作成は行いません。

## トラブルシューティング

### noVNCが開かない

Codespace内で次を実行します。

```bash
status-chromium.sh
cat "${XDG_RUNTIME_DIR:-/tmp/runtime-$USER}/chromium-codespace/novnc.log"
```

Portsパネルで6080がForwardedになっていること、VisibilityがPrivateであることを確認してください。Codespaceを再ビルドした場合は、ポートが再表示されるまで少し待ってください。

### Chromiumだけ起動しない

```bash
cat "${XDG_RUNTIME_DIR:-/tmp/runtime-$USER}/chromium-codespace/chromium.log"
stop-chromium.sh
start-chromium.sh
```

Ubuntuの`chromium-browser`はSnapへの移行パッケージであり、Dev Container内ではSnapを使用しないため、Dockerfileでは署名付きGoogle公式APTリポジトリのStable版（Chromiumエンジン）を使用しています。メモリ不足を避けるため、Codespaceのマシンサイズを上げることも検討してください。`--no-sandbox` はセキュリティを下げるため、この構成では使用していません。

### Actionsが403になる

`CODESPACES_TOKEN` が空でないこと、トークンが失効していないこと、対象ユーザーがCodespaceの所有者であること、Fine-grained tokenに対象リポジトリへのアクセスとCodespaces lifecycle adminのWrite権限があることを確認してください。Actionsの `permissions` だけでは外部PATの権限を拡張できません。

### Actionsが404になる

入力したCodespace名が正確か、トークンの所有ユーザーがそのCodespaceの所有者かを確認してください。STOP直後やSTART直後はGitHub側の状態反映に時間がかかる場合があります。

## 検証について

このリポジトリ上で、JSON・Shell・YAMLの静的検証と、利用可能なツールによるDockerfile検証を実施します。Codespacesの実環境・GitHub Actionsランナー・GitHub APIに対する実行確認は、このSandboxからは成功を保証できないため、初回Codespace作成後に手動で確認してください。
