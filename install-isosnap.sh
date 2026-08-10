#!/bin/bash
# ============================================================
#  install-isosnap.sh
#  Penguins-Eggs インストールスクリプト
#  (antiX の iso-snapshot に相当する Live ISO 作成ツール)
#  Ubuntu / Debian 系 向け
#  GitHub (https://github.com/hirogura/isosnap) から取得してインストール
# ============================================================
set -euo pipefail

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
info()  { echo -e "${GREEN}[INFO]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*"; exit 1; }

# --- 設定 ---------------------------------------------------------------
REPO_URL="https://github.com/hirogura/isosnap.git"
REPO_BRANCH="main"
INSTALL_DIR="/opt/isosnap"

# --- root チェック --------------------------------------------------------
if [[ $EUID -ne 0 ]]; then
    error "このスクリプトは root 権限で実行してください。\n使用方法: sudo bash $0"
fi

# --- 必要なコマンドの確認 --------------------------------------------------
for cmd in git curl gpg apt-get; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        info "$cmd が見つかりません。インストールします..."
        apt-get install -y "$cmd"
    fi
done

# --- スクリプト本体の取得 (GitHub から) ------------------------------------
info "GitHub リポジトリからスクリプトを取得しています..."
if [[ -d "$INSTALL_DIR/.git" ]]; then
    info "既存のインストールを最新版に更新しています: $INSTALL_DIR"
    git -C "$INSTALL_DIR" fetch origin
    git -C "$INSTALL_DIR" reset --hard "origin/$REPO_BRANCH"
elif [[ -e "$INSTALL_DIR" ]]; then
    warn "$INSTALL_DIR が存在しますが git リポジトリではありません。"
    BACKUP_DIR="${INSTALL_DIR}.bak.$(date +%Y%m%d%H%M%S)"
    warn "既存ファイルを $BACKUP_DIR にバックアップします..."
    mv "$INSTALL_DIR" "$BACKUP_DIR"
    git clone -b "$REPO_BRANCH" "$REPO_URL" "$INSTALL_DIR"
else
    git clone -b "$REPO_BRANCH" "$REPO_URL" "$INSTALL_DIR"
fi
chmod +x "$INSTALL_DIR/isosnap.sh" "$INSTALL_DIR/install-isosnap.sh"
info "スクリプトを取得しました: $INSTALL_DIR"

# --- リポジトリ用 GPG キーの追加 --------------------------------------------
KEY_URL="https://penguins-eggs.net/repos/KEY.asc"
KEYRING="/usr/share/keyrings/penguins-eggs-repos.gpg"
SOURCELIST="/etc/apt/sources.list.d/penguins-eggs-repos.list"

info "Penguins-Eggs の GPG キーを取得しています..."
curl -fsSL "$KEY_URL" | gpg --dearmor -o "$KEYRING"
chmod 644 "$KEYRING"

# --- リポジトリの追加 -------------------------------------------------------
if [[ -f "$SOURCELIST" ]]; then
    warn "リポジトリ設定が既に存在します: $SOURCELIST"
else
    info "APT リポジトリを追加しています..."
    echo "deb [signed-by=$KEYRING] https://penguins-eggs.net/repos/deb stable main" \
        > "$SOURCELIST"
fi

# --- インストール -----------------------------------------------------------
info "パッケージ一覧を更新しています..."
apt-get update

info "penguins-eggs をインストールしています..."
DEBIAN_FRONTEND=noninteractive apt-get install -y penguins-eggs

# --- オプション: Calamares (GUI インストーラー) --------------------------------
if [[ "${INSTALL_CALAMARES:-}" == "yes" ]]; then
    info "Calamares (GUI インストーラー) をインストールしています..."
    eggs calamares --install || warn "Calamares のインストールに失敗しました (無視して続行)。"
fi

# --- 確認 ------------------------------------------------------------------
if command -v eggs >/dev/null 2>&1; then
    info "インストール完了！ eggs のバージョン:"
    eggs version || true
    echo
    info "次のコマンドで Live ISO を作成できます:"
    info "  sudo bash /opt/isosnap/isosnap.sh"
else
    error "インストールに失敗しました。ログを確認してください。"
fi
