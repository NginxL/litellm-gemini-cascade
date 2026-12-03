#!/bin/sh
set -eu

curl http://127.0.0.1:4000/v1/chat/completions \
  -H "Authorization: Bearer sk-local-litellm" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gemini-free-cascade",
    "messages": [{"role": "user", "content": "Ping"}]
  }'
