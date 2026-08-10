# isosnap

[antiX](https://antixlinux.com/) の `iso-snapshot` に相当する、現在のシステムをインストール可能な **Live ISO** に変換するスクリプト集です。バックエンドに [Penguins-Eggs](https://penguins-eggs.net/) を使用します。Ubuntu / Debian 系で動作します。

- `install-isosnap.sh` : Penguins-Eggs のインストールとスクリプト本体のセットアップ
- `isosnap.sh` : Live ISO の作成を実行

## インストール方法

下記のいずれかでインストールします。どちらも root 権限が必要です。

### 方法 1 : GitHub から直接インストール (推奨)

```bash
curl -fsSL https://raw.githubusercontent.com/hirogura/isosnap/main/install-isosnap.sh | sudo bash
```

- `/opt/isosnap` にスクリプト一式を取得
- Penguins-Eggs の APT リポジトリ追加と本体のインストールを自動で行います
- 再実行すると最新版に更新されます (`git pull` 相当)

### 方法 2 : リポジトリを取得してからインストール

```bash
git clone https://github.com/hirogura/isosnap.git /opt/isosnap
sudo bash /opt/isosnap/install-isosnap.sh
```

### 更新方法

再インストールと同じ手順を実行するだけで最新版に更新できます。

```bash
sudo bash /opt/isosnap/install-isosnap.sh
```

## 使用方法

```bash
sudo bash /opt/isosnap/isosnap.sh [オプション]
```

| オプション | 説明 |
| --- | --- |
| `-c, --clone` | ユーザーデータ込み (ユーザーと `/home` を含める) |
| `-y, --crypted` | ユーザーデータを LUKS 暗号化して保存 |
| `-o, --output <ディレクトリ>` | ISO の出力先を指定 (既定: `/home/eggs`) |
| `-h, --help` | ヘルプを表示 |

実行例:

```bash
sudo bash /opt/isosnap/isosnap.sh                  # 標準の Live ISO
sudo bash /opt/isosnap/isosnap.sh --clone          # 自分のデータを残す ISO
sudo bash /opt/isosnap/isosnap.sh --crypted        # データを暗号化した ISO
sudo bash /opt/isosnap/isosnap.sh -o /mnt/iso      # 出力先を指定
```

作成される ISO は `/home/eggs` (指定時はそのディレクトリ) に保存されます。

## アンインストール方法

以下の手順で Penguins-Eggs とスクリプトを完全に削除できます。

### 1. Penguins-Eggs のアンインストール

```bash
sudo apt-get remove --purge penguins-eggs
sudo apt-get autoremove
```

### 2. APT リポジトリ設定と GPG キーの削除

```bash
sudo rm -f /etc/apt/sources.list.d/penguins-eggs-repos.list
sudo rm -f /usr/share/keyrings/penguins-eggs-repos.gpg
sudo apt-get update
```

### 3. スクリプト一式の削除

```bash
sudo rm -rf /opt/isosnap
```

> 注意: 作成済みの ISO は `/home/eggs` に保存されています。必要に応じて先に退避してください。

## トラブルシューティング

### Live 起動後にデスクトップの「Install」アイコンが実行できない

GNOME などのデスクトップ環境では、セキュリティ上の理由から「信頼されていない `.desktop` ファイル」は実行を拒否されます。「右クリック → 起動を許可」を選んでも許可にならない場合は、以下のいずれかで回避できます。

- **GUI インストーラー (Calamares) をターミナルから直接起動**
  ```bash
  sudo calamares
  ```
- **テキスト版インストーラー (Krill) を使う**
  ```bash
  sudo eggs install
  ```
- **アイコンを手動で信頼する** (その後ログアウト → 再ログイン、または F5 でリフレッシュ)
  ```bash
  chmod +x ~/Desktop/install-*.desktop
  gio set ~/Desktop/install-*.desktop metadata::trusted true
  ```

> 参考: Penguins-Eggs の更新版はこの問題を自動対処している場合があります。`sudo apt-get update && sudo apt-get install --only-upgrade penguins-eggs` で更新してから ISO を作り直すと解消される可能性があります。

## ライセンス

このプロジェクトは [MIT License](LICENSE) の下で公開されています。詳細は [LICENSE](LICENSE) を参照してください。
