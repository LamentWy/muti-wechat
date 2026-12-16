#!/bin/bash
#
# install.sh - 安装 another-wechat 命令（只安装命令本身，不复制微信）
#
# 用法：
#   curl -fsSL https://raw.githubusercontent.com/LamentWy/muti-wechat/main/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/LamentWy/muti-wechat/main/install.sh | bash -s -- --with-app
#   ./install.sh [--with-app]
#
# --with-app  安装 another-wechat 后顺便执行 another-wechat install 生成工作微信
#
# 环境变量（可选）：
#   ANOTHER_WECHAT_INSTALL_DIR  命令安装目录，默认 /usr/local/bin；不可写时使用 ~/.local/bin
#   ANOTHER_WECHAT_REPO_RAW     another-wechat 下载地址前缀，默认 GitHub 仓库 main 分支
#
set -euo pipefail

REPO_RAW="${ANOTHER_WECHAT_REPO_RAW:-https://raw.githubusercontent.com/LamentWy/muti-wechat/main}"
SCRIPT_URL="${REPO_RAW}/another-wechat"

log() { printf '%s\n' "$*"; }
die() { printf 'install.sh: %s\n' "$*" >&2; exit 1; }

with_app=0
for arg in "$@"; do
    case "$arg" in
        --with-app) with_app=1 ;;
        -h|--help)
            log "用法：install.sh [--with-app]"
            exit 0
            ;;
        *) die "未知参数：$arg" ;;
    esac
done

[ "$(uname -s)" = "Darwin" ] || die "仅支持 macOS"

if [ -n "${ANOTHER_WECHAT_INSTALL_DIR:-}" ]; then
    install_dir="$ANOTHER_WECHAT_INSTALL_DIR"
elif [ -w /usr/local/bin ]; then
    install_dir="/usr/local/bin"
else
    install_dir="$HOME/.local/bin"
fi
mkdir -p "$install_dir" || die "无法创建安装目录：$install_dir"

tmp="$(mktemp "${TMPDIR:-/tmp}/another-wechat.XXXXXX")" || die "无法创建临时文件"
trap 'rm -f "$tmp"' EXIT

# 本地运行 install.sh 时用同目录的 another-wechat；通过 curl | bash 运行时从 GitHub 下载。
script_path="${BASH_SOURCE[0]:-}"
script_dir=""
if [ -n "$script_path" ] && [ -f "$script_path" ]; then
    script_dir="$(cd "$(dirname "$script_path")" 2>/dev/null && pwd -P)" || true
fi

if [ -n "$script_dir" ] && [ -f "$script_dir/another-wechat" ]; then
    cp "$script_dir/another-wechat" "$tmp" || die "复制失败：$script_dir/another-wechat"
elif command -v curl >/dev/null 2>&1; then
    curl -fsSL "$SCRIPT_URL" -o "$tmp" || die "下载失败：$SCRIPT_URL"
else
    die "找不到 curl，无法下载 another-wechat"
fi

head -n 1 "$tmp" | grep -q '^#!/bin/bash' || die "another-wechat 内容无效"
install -m 755 "$tmp" "$install_dir/another-wechat" || die "写入失败：$install_dir/another-wechat"

log "已安装：$install_dir/another-wechat"
case ":$PATH:" in
    *":$install_dir:"*) ;;
    *) log "提示：$install_dir 不在 PATH 中，请把它加入 PATH。" ;;
esac

if [ "$with_app" -eq 1 ]; then
    "$install_dir/another-wechat" install
else
    log "下一步：运行 another-wechat install 安装工作微信。"
fi
