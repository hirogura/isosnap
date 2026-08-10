#!/bin/bash
# ============================================================
#  isosnap.sh
#  Penguins-Eggs を使った Live ISO スナップショット作成スクリプト
#  (antiX の iso-snapshot に相当)
#  対応: penguins-eggs (oa/coa edition) の coa produce
# ============================================================
set -euo pipefail

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
info()  { echo -e "${GREEN}[INFO]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*"; exit 1; }

# --- 既定値 --------------------------------------------------------------
USERDATA_MODE=""     # "" | --clone | --crypted
OUTPUT_DIR=""        # coa produce --path で指定

usage() {
    cat <<'EOF'
使用方法: sudo bash isosnap.sh [オプション]

現在のシステムを Live ISO (インストール可能な ISO) に変換します。
antiX の iso-snapshot 相当の機能を Penguins-Eggs で実現します。

オプション:
  -c, --clone              ユーザーデータ込み (ユーザーと /home を含める)
  -y, --crypted            ユーザーデータを LUKS 暗号化して保存
  -o, --output <ディレクトリ>  ISO の出力先を指定 (既定: /home/eggs)
  -h, --help               このヘルプを表示

実行例:
  sudo bash isosnap.sh                      # 標準の Live ISO
  sudo bash isosnap.sh --clone              # 自分のデータを残す ISO
  sudo bash isosnap.sh --crypted            # データを暗号化した ISO
  sudo bash isosnap.sh -o /mnt/iso          # 出力先を指定

備考:
  ISO 名は自動生成されます (egg-of_[distro]-[codename]-[hostname]_[arch]_[時刻].iso)
  圧縮設定は coa config で変更できます (既定は高速圧縮)
EOF
}

# --- 引数解析 ------------------------------------------------------------
while [[ $# -gt 0 ]]; do
    case "$1" in
        -c|--clone)           USERDATA_MODE="--clone"; shift ;;
        -y|--crypted)         USERDATA_MODE="--crypted"; shift ;;
        -o|--output)          OUTPUT_DIR="$2"; shift 2 ;;
        -h|--help)            usage; exit 0 ;;
        *) error "不明なオプション: $1 (--help で確認できます)" ;;
    esac
done

# --- root チェック -------------------------------------------------------
if [[ $EUID -ne 0 ]]; then
    error "このスクリプトは root 権限で実行してください。\n使用方法: sudo bash $0"
fi

# --- eggs / coa の検出 ---------------------------------------------------
if command -v eggs >/dev/null 2>&1; then
    EGGS_CMD="eggs"
elif command -v coa >/dev/null 2>&1; then
    EGGS_CMD="coa"
else
    error "eggs/coa が見つかりません。先にインストールしてください:\n  sudo bash /opt/isosnap/install-isosnap.sh"
fi
info "使用コマンド: $EGGS_CMD"

# --- プロデュース サブコマンドの確認 ----------------------------------------
if ! $EGGS_CMD produce --help >/dev/null 2>&1; then
    if $EGGS_CMD remaster --help >/dev/null 2>&1; then
        PRODUCE_CMD="remaster"
    else
        error "produce/remaster サブコマンドが見つかりません。"
    fi
else
    PRODUCE_CMD="produce"
fi

# --- 出力先 --------------------------------------------------------------
OUTPUT_ARGS=""
if [[ -n "$OUTPUT_DIR" ]]; then
    mkdir -p "$OUTPUT_DIR"
    OUTPUT_ARGS="--path $OUTPUT_DIR"
    info "出力先を設定しました: $OUTPUT_DIR"
else
    OUTPUT_DIR="/home/eggs"
fi

# --- 設定の確認 ----------------------------------------------------------
echo "==================================================="
echo "  実行内容の確認"
echo "==================================================="
echo "  ISO 名       : 自動生成 (ホスト名: $(hostname))"
case "$USERDATA_MODE" in
    --clone)   echo "  ユーザーデータ: 含める (--clone)" ;;
    --crypted) echo "  ユーザーデータ: 含める + LUKS 暗号化 (--crypted)" ;;
    *)         echo "  ユーザーデータ: 含めない (--clone で含める)" ;;
esac
echo "  出力先       : $OUTPUT_DIR"
echo "==================================================="
read -r -p "この内容で Live ISO を作成しますか？ [y/N] " answer
case "$answer" in
    [yY]|[yY][eE][sS]) ;;
    *) echo "中止しました。"; exit 0 ;;
esac

# --- 実行 ----------------------------------------------------------------
info "Live ISO の作成を開始します。完了まで数十分かかることがあります..."
$EGGS_CMD $PRODUCE_CMD $USERDATA_MODE $OUTPUT_ARGS

# --- 結果の表示 ----------------------------------------------------------
ISO="$(find "$OUTPUT_DIR" -maxdepth 1 -name '*.iso' -printf '%T@ %p\n' 2>/dev/null \
    | sort -rn | head -1 | cut -d' ' -f2-)"
if [[ -n "$ISO" ]]; then
    info "作成が完了しました: $ISO"
    ls -lh "$ISO"
    echo
    info "USB に書き込むには (例):"
    info "  sudo dd if=\"$ISO\" of=/dev/sdX bs=4M status=progress"
    warn "注意: /dev/sdX は正しいデバイスに置き換えてください。間違うとデータが失われます。"
else
    warn "ISO ファイルが見つかりません。$OUTPUT_DIR を確認してください。"
fi
