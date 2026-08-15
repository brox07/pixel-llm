#!/bin/bash
set -euo pipefail

LLAMA_BIN="${LLAMA_BIN:-$HOME/llama.cpp/build/bin/llama-cli}"
MODEL="${MODEL:-$HOME/models/Llama-3.2-1B-Instruct-Q4_K_M.gguf}"
THREADS="${THREADS:-4}"

if [ ! -x "$LLAMA_BIN" ]; then
  echo "llama-cli not found at $LLAMA_BIN - build llama.cpp first (see README)."
  exit 1
fi

if [ ! -f "$MODEL" ]; then
  echo "Model not found at $MODEL - download it first (see README)."
  exit 1
fi

echo "==========================================="
echo "Running Llama 3.2 1B (${THREADS} threads)"
exec "$LLAMA_BIN" \
  -m "$MODEL" \
  -c 2048 \
  --temp 0.7 \
  -p "You are a lightweight AI server running on an old smartphone." \
  -cnv \
  -t "$THREADS"
