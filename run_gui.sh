#!/usr/bin/env bash
# 用法：./run_gui.sh [图片文件夹] [端口]
set -e
DIR="${1:-}"
PORT="${2:-7860}"
python3 -m image_tagger.app --dir "$DIR" --port "$PORT"
