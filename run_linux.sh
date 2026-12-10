#!/usr/bin/env bash
set -e
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Starting Intel OpenVINO AI Server on ws://127.0.0.1:8000/infer ..."
"$ROOT_DIR/.venv/bin/uvicorn" ai_server.server:app --host 127.0.0.1 --port 8000 &
SERVER_PID=$!
trap 'kill $SERVER_PID 2>/dev/null || true' EXIT

sleep 2
echo "Launching Guardian Protocol in Godot 4.3 ..."
"$ROOT_DIR/tools/godot4/Godot_v4.3-stable_linux.x86_64" --path "$ROOT_DIR/game"
