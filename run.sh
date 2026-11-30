#!/usr/bin/env bash
# 一键启动脚本。
# feature 分支：本地开发模式（后端 + 前端热重载），可用 --docker 改用 compose.dev.yaml。
# main 分支：Docker 生产模式（compose.prod.yaml，dagu start-all）。
set -eu

ROOT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
cd "$ROOT_DIR"

LOG_DIR="$ROOT_DIR/.local/logs"
RUN_DIR="$ROOT_DIR/.local/run"
BACKEND_PID_FILE="$RUN_DIR/backend.pid"
FRONTEND_PID_FILE="$RUN_DIR/frontend.pid"
FRONTEND_PORT=8081

USE_DOCKER=0

usage() {
  cat <<'EOF'
用法: ./run.sh [--docker]

  （无参数）  feature 分支：本地开发模式（后端 + 前端热重载）
              main 分支：生产模式（compose.prod.yaml）
  --docker    feature 分支改用 Docker 开发栈（compose.dev.yaml）
EOF
}

for arg in "$@"; do
  case "$arg" in
    --docker) USE_DOCKER=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "错误：未知参数 $arg" >&2; usage >&2; exit 2 ;;
  esac
done

current_branch() {
  if ! command -v git >/dev/null 2>&1; then
    echo "错误：未找到 git，无法判断当前分支。" >&2
    exit 1
  fi
  branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)
  if [ -z "$branch" ] || [ "$branch" = "HEAD" ]; then
    echo "错误：无法判断当前 git 分支。" >&2
    exit 1
  fi
  echo "$branch"
}

load_env() {
  if [ ! -f .env ]; then
    if [ -f .env.example ]; then
      cp .env.example .env
      echo "首次运行：已根据 .env.example 生成 .env"
    else
      echo "错误：缺少 .env，且 .env.example 不存在。" >&2
      echo "修复：创建 .env（参考仓库模板 .env.example），至少设置 DAGU_PORT=8080。" >&2
      exit 1
    fi
  fi
  set -a
  # shellcheck disable=SC1091
  . ./.env
  set +a
  PORT=${DAGU_PORT:-8080}
}

require_local_tools() {
  missing=""
  for tool in go pnpm make; do
    if ! command -v "$tool" >/dev/null 2>&1; then
      missing="$missing $tool"
    fi
  done
  if [ -n "$missing" ]; then
    echo "错误：缺少本地开发依赖：$missing" >&2
    echo "修复：安装 Go 1.27+、Node.js 20+、pnpm（npm install -g pnpm）与 GNU Make 后重试。" >&2
    exit 1
  fi
}

require_docker() {
  if ! command -v docker >/dev/null 2>&1; then
    echo "错误：未找到 docker，请先安装 Docker。" >&2
    exit 1
  fi
  if ! docker compose version >/dev/null 2>&1; then
    echo "错误：docker compose 不可用，请安装 Docker Compose v2。" >&2
    exit 1
  fi
}

is_running() {
  pid_file=$1
  [ -f "$pid_file" ] || return 1
  pid=$(cat "$pid_file" 2>/dev/null) || return 1
  [ -n "$pid" ] || return 1
  kill -0 "$pid" 2>/dev/null
}

start_backend() {
  if is_running "$BACKEND_PID_FILE"; then
    echo "后端已在运行（PID $(cat "$BACKEND_PID_FILE")），跳过启动。"
    return
  fi
  echo "构建后端（make bin）..."
  make bin
  : > "$LOG_DIR/backend.log"
  nohup "$ROOT_DIR/.local/bin/dagu" server >>"$LOG_DIR/backend.log" 2>&1 </dev/null &
  echo $! > "$BACKEND_PID_FILE"
  sleep 2
  if ! is_running "$BACKEND_PID_FILE"; then
    echo "错误：后端启动失败（端口 $PORT 可能被占用），日志末尾：" >&2
    tail -n 20 "$LOG_DIR/backend.log" >&2 || true
    exit 1
  fi
}

start_frontend() {
  if is_running "$FRONTEND_PID_FILE"; then
    echo "前端已在运行（PID $(cat "$FRONTEND_PID_FILE")），跳过启动。"
    return
  fi
  : > "$LOG_DIR/frontend.log"
  (
    cd ui
    nohup pnpm dev >>"$LOG_DIR/frontend.log" 2>&1 </dev/null &
    echo $! > "$FRONTEND_PID_FILE"
  )
  sleep 3
  if ! is_running "$FRONTEND_PID_FILE"; then
    echo "错误：前端启动失败（端口 $FRONTEND_PORT 可能被占用），日志末尾：" >&2
    tail -n 20 "$LOG_DIR/frontend.log" >&2 || true
    exit 1
  fi
}

start_dev() {
  require_local_tools
  mkdir -p "$LOG_DIR" "$RUN_DIR"
  if [ ! -d ui/node_modules ]; then
    echo "安装前端依赖（pnpm install --frozen-lockfile）..."
    ( cd ui && pnpm install --frozen-lockfile )
  fi
  start_backend
  start_frontend
  echo
  echo "后端: http://localhost:$PORT （日志 .local/logs/backend.log）"
  echo "前端: http://localhost:$FRONTEND_PORT （日志 .local/logs/frontend.log）"
  echo "停止服务: ./stop.sh"
}

start_dev_docker() {
  require_docker
  echo "构建并启动 Docker 开发栈（compose.dev.yaml）..."
  docker compose -f compose.dev.yaml up -d --build
  echo
  echo "后端: http://localhost:$PORT"
  echo "前端: http://localhost:$FRONTEND_PORT"
  echo "停止服务: ./stop.sh --docker"
}

start_prod() {
  require_docker
  if [ ! -f VERSION ]; then
    echo "错误：缺少 VERSION 文件，无法确定生产版本号。" >&2
    echo "修复：在仓库根目录创建 VERSION 文件，内容为版本号（例如 0.1.0）。" >&2
    exit 1
  fi
  VERSION=$(tr -d '[:space:]' < VERSION)
  if [ -z "$VERSION" ]; then
    echo "错误：VERSION 文件内容为空。" >&2
    exit 1
  fi
  export VERSION
  echo "构建并启动生产栈（compose.prod.yaml，版本 $VERSION）..."
  docker compose -f compose.prod.yaml up -d --build
  echo
  echo "访问地址: http://localhost:$PORT"
  echo "停止服务: ./stop.sh"
}

load_env
BRANCH=$(current_branch)

case "$BRANCH" in
  feature)
    if [ "$USE_DOCKER" -eq 1 ]; then
      start_dev_docker
    else
      start_dev
    fi
    ;;
  main)
    start_prod
    ;;
  *)
    echo "错误：当前分支为 $BRANCH，仅支持 feature（开发模式）与 main（生产模式）。" >&2
    exit 1
    ;;
esac
