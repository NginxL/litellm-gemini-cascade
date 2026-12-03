#!/bin/sh
set -eu

CONFIG="${CONFIG_FILE:-/app/config.yaml}"
if [ -z "${CONFIG_FILE:-}" ] && [ -f /app/config.generated.yaml ]; then
  CONFIG=/app/config.generated.yaml
fi

exec litellm --config "$CONFIG" --host "${HOST:-0.0.0.0}" --port "${PORT:-4000}" "$@"
