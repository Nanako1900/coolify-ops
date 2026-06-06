#!/bin/sh
# coolify-ops 一键安装：文档镜像（增量）+ Claude Code 技能 + 镜像路径自动改写
set -e

ROOT="$(cd "$(dirname "$0")" && pwd)"
SKILL_SRC="$ROOT/skills/coolify-ops/SKILL.md"
SKILL_DST="${HOME}/.claude/skills/coolify-ops"
CANONICAL_ROOT="/Users/nanako/Dropbox/SProject/coolify-ops"

if ! command -v npx >/dev/null 2>&1; then
  echo "错误：需要 Node.js（npx）。请先安装 Node.js >= 20：https://nodejs.org" >&2
  exit 1
fi

if [ ! -f "$SKILL_SRC" ]; then
  echo "错误：找不到 $SKILL_SRC（请在仓库根目录运行 ./install.sh）" >&2
  exit 1
fi

echo "==> [1/3] 下载/更新 Coolify 文档镜像（需联网；首次会安装 docsdl 包并全量下载约 1-2 分钟，之后为增量）"
npx docsdl https://coolify.io/docs -o "$ROOT/docs"

echo "==> [2/3] 把技能内镜像路径改写为 $ROOT"
# 转义 sed 替换串中的特殊字符（\ & 与分隔符 |），路径含特殊字符也安全
ROOT_ESC=$(printf '%s\n' "$ROOT" | sed 's/[\\&|]/\\&/g')

echo "==> [3/3] 安装技能到 $SKILL_DST"
mkdir -p "$SKILL_DST"
sed "s|$CANONICAL_ROOT|$ROOT_ESC|g" "$SKILL_SRC" > "$SKILL_DST/SKILL.md"

echo ""
echo "完成。操作集群前请设置："
echo '  export COOLIFY_BASE_URL="https://<your-instance>"'
echo '  export COOLIFY_API_TOKEN="..."   # Coolify UI: Keys & Tokens → API tokens'
