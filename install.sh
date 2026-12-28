#!/bin/bash
# Vibe Learning（WorkBuddy 版）：安装，或者更新到最新（只支持 Mac）。
#
#   cd vibe-learning && bash install.sh
#
# 做的事：
#   1. 看看本机有没有能回答的 AI 命令行：WorkBuddy 的 codebuddy 优先，其次 Claude Code（没有也能先装，页面等装好再问）
#   2. 把程序复制到 ~/.workbuddy/skills/vibe-learning/（它是一个 WorkBuddy skill，在 WorkBuddy 里打 /vibe-learning 就能用）
#   3. 找一个 18 版以上的 Node；没有就下载官方的一份，只放在 ~/.vibe-learning/_node/，不动系统
#   4. 运行 setup.mjs：在「应用程序」里做 Vibe Learning 图标、桌面放一个快捷方式、打开首页
# 学习记录在 ~/.vibe-learning/，更新时不动。
#
# 源文件夹从哪来：VIBE_LEARNING_SOURCE → 这个脚本所在的文件夹（仓库里）→ 上次装的时候记下的（$DATA/.source）
# 测试用的环境变量（平时不用）：VIBE_LEARNING_SOURCE（从本地文件夹装）、VIBE_LEARNING_DIR（装到哪）、
# VIBE_LEARNING_HOME（数据目录）、VIBE_LEARNING_APP_DIR、VIBE_LEARNING_DESKTOP、VIBE_LEARNING_NO_OPEN、VIBE_LEARNING_NODE_DOWNLOAD
set -euo pipefail

# 整个脚本包在 main 里，出错前的输出不会被截断
main() {

  DIR="${VIBE_LEARNING_DIR:-$HOME/.workbuddy/skills/vibe-learning}"
  DATA="${VIBE_LEARNING_HOME:-$HOME/.vibe-learning}"
  NODE_MAJOR=22

  step() { printf '\n▶ %s\n' "$*"; }
  fail() { printf '\n✗ 没装好：%s\n' "$*" >&2; exit 1; }

  [ "$(uname -s)" = "Darwin" ] || fail "Vibe Learning 目前只支持 Mac。"

  # ---------- 1. AI 命令行 ----------
  step "检查 AI 命令行"
  CB="$(command -v codebuddy 2>/dev/null || true)"
  CL="$(command -v claude 2>/dev/null || true)"
  if [ -n "$CB" ]; then
    echo "  找到了 WorkBuddy 的 codebuddy：$CB"
  elif [ -n "$CL" ]; then
    echo "  没找到 codebuddy（WorkBuddy Code CLI）；找到了 Claude Code：${CL}（页面会先用它回答）"
  else
    echo "  既没找到 codebuddy（WorkBuddy Code CLI），也没找到 Claude Code。"
    echo "  页面要等装好并登录其中一个才能回答，见 README 的「安装」。"
  fi

  # ---------- 2. 程序 ----------
  step "复制 Vibe Learning"
  mkdir -p "$(dirname "$DIR")"
  if [ -e "$DIR" ] && [ ! -f "$DIR/serve.mjs" ]; then
    fail "$DIR 已经有别的东西了（不是 Vibe Learning）。挪走它再运行一次。"
  fi
  SELF_DIR="$(cd "$(dirname "$0")" && pwd)"
  SRC="${VIBE_LEARNING_SOURCE:-}"
  if [ -z "$SRC" ] && [ -f "$SELF_DIR/serve.mjs" ] && [ "$SELF_DIR" != "$DIR" ]; then SRC="$SELF_DIR"; fi
  if [ -z "$SRC" ] && [ -f "$DATA/.source" ]; then SRC="$(cat "$DATA/.source")"; fi
  if [ -n "$SRC" ]; then
    [ -f "$SRC/serve.mjs" ] || fail "$SRC 里没有 serve.mjs，不是 Vibe Learning 的文件夹。"
    if [ "$SRC" != "$DIR" ]; then
      mkdir -p "$DIR"
      rsync -a --delete --exclude .git --exclude local "$SRC/" "$DIR/"
    fi
    mkdir -p "$DATA"
    printf '%s\n' "$SRC" > "$DATA/.source"
    echo "  从 $SRC 复制好了"
  elif [ -f "$DIR/serve.mjs" ]; then
    echo "  已经装在 ${DIR}；没找到源文件夹，只重做图标和首页"
  else
    fail "没找到 Vibe Learning 的源文件夹：请在 vibe-learning 仓库文件夹里运行 bash install.sh。"
  fi

  # ---------- 3. Node ----------
  step "检查 Node"
  node_ok() { [ -x "$1" ] && [ "$("$1" -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0)" -ge 18 ]; }
  NODE=""
  # VIBE_LEARNING_NODE_DOWNLOAD=1：测试用，不管有没有 Node 都下载一份
  if [ -z "${VIBE_LEARNING_NODE_DOWNLOAD:-}" ]; then
    for n in "$DATA/_node/bin/node" "$(command -v node 2>/dev/null || true)" /opt/homebrew/bin/node /usr/local/bin/node; do
      if [ -z "$NODE" ] && [ -n "$n" ] && node_ok "$n"; then NODE="$n"; fi
    done
  fi
  if [ -z "$NODE" ]; then
    case "$(uname -m)" in arm64) ARCH=arm64 ;; x86_64) ARCH=x64 ;; *) fail "不认识这台 Mac 的芯片：$(uname -m)" ;; esac
    TMPN="$(mktemp -d)"
    got=""
    # 官方源连不上时，换国内的镜像（内容一样，下面会对校验码）
    for base in "https://nodejs.org/dist/latest-v$NODE_MAJOR.x" "https://npmmirror.com/mirrors/node/latest-v$NODE_MAJOR.x"; do
      echo "  没有合适的 Node，从 $(echo "$base" | cut -d/ -f3) 下载一份（只给 Vibe Learning 用）"
      sums="$(curl -fsSL --retry 3 --retry-delay 2 --retry-all-errors --max-time 60 "$base/SHASUMS256.txt")" || continue
      file="$(printf '%s\n' "$sums" | awk -v a="darwin-$ARCH.tar.gz" '$2 ~ a"$" {print $2; exit}')"
      want="$(printf '%s\n' "$sums" | awk -v f="$file" '$2 == f {print $1; exit}')"
      [ -n "$file" ] && [ -n "$want" ] || continue
      curl -fsSL --retry 3 --retry-delay 2 --retry-all-errors --max-time 900 -o "$TMPN/$file" "$base/$file" || continue
      [ "$(shasum -a 256 "$TMPN/$file" | awk '{print $1}')" = "$want" ] || { echo "  校验码对不上，换一个源"; continue; }
      got="$TMPN/$file"; break
    done
    [ -n "$got" ] || fail "Node 下载失败，看看网络。也可以自己从 https://nodejs.org 装好 Node，再运行一次。"
    rm -rf "$DATA/_node"; mkdir -p "$DATA/_node"
    tar -xzf "$got" -C "$DATA/_node" --strip-components 1
    rm -rf "$TMPN"
    NODE="$DATA/_node/bin/node"
    node_ok "$NODE" || fail "Node 装上了却运行不了：$NODE"
  fi
  echo "  用这个：${NODE}（$("$NODE" -v)）"

  # ---------- 4. 图标、快捷方式、打开 ----------
  step "做图标，打开首页"
  VIBE_LEARNING_HOME="$DATA" "$NODE" "$DIR/setup.mjs"
}

main "$@"
