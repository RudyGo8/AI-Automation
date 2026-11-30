#!/usr/bin/env bash
# 一键停止脚本，与 run.sh 的分支分流保持一致。
set -eu

ROOT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
cd "$ROOT_DIR"

RUN_DIR="$ROOT_DIR/.local/run"

USE_DOCKER=0

usage() {
  cat <<'EOF'
用法: ./stop.sh [--docker]

  （无参数）  feature 分支：停止本地后端与前端进程
              main 分支：停止生产栈（compose.prod.yaml）
  --docker    关闭 Docker 开发栈（compose.dev.yaml）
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

stop_process() {
  pid_file=$1
  name=$2
  if [ ! -f "$pid_file" ]; then
    echo "$name未运行。"
    return
  fi
  pid=$(cat "$pid_file" 2>/dev/null || true)
  if [ -z "$pid" ] || ! kill -0 "$pid" 2>/dev/null; then
    echo "$name未运行，清理 PID 文件。"
    rm -f "$pid_file"
    return
  fi
  echo "停止$name（PID $pid）..."
  kill -TERM "$pid" 2>/dev/null || true
  waited=0
  while kill -0 "$pid" 2>/dev/null && [ "$waited" -lt 30 ]; do
    sleep 1
    waited=$((waited + 1))
  done
  if kill -0 "$pid" 2>/dev/null; then
    echo "$name未在 30 秒内退出，强制结束。"
    kill -KILL "$pid" 2>/dev/null || true
  fi
  rm -f "$pid_file"
}

stop_dev() {
  if [ "$USE_DOCKER" -eq 1 ]; then
    require_docker
    if [ -z "$(docker compose -f compose.dev.yaml ps -q)" ]; then
      echo "Docker 开发栈未运行。"
      return
    fi
    docker compose -f compose.dev.yaml down
    echo "Docker 开发栈已停止。"
    return
  fi
  stop_process "$RUN_DIR/backend.pid" "后端"
  stop_process "$RUN_DIR/frontend.pid" "前端"
  echo "提示：若开发栈是用 ./run.sh --docker 启动的，请改用 ./stop.sh --docker。"
}

stop_prod() {
  require_docker
  if [ -z "$(docker compose -f compose.prod.yaml ps -q)" ]; then
    echo "生产栈未运行。"
    return
  fi
  docker compose -f compose.prod.yaml down
  echo "生产栈已停止。"
}

BRANCH=$(current_branch)

case "$BRANCH" in
  feature)
    stop_dev
    ;;
  main)
    stop_prod
    ;;
  *)
    echo "错误：当前分支为 $BRANCH，仅支持 feature（开发模式）与 main（生产模式）。" >&2
    exit 1
    ;;
esac
