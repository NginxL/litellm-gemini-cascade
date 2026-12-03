# Examples

Small, copy-pasteable clients for the local proxy.

- `opencode.jsonc` — OpenCode provider config.
- `python_client.py` — OpenAI Python SDK (`pip install openai`).
- `curl.sh` — raw HTTP request.
- `request.json` — minimal chat-completions request body for `curl --data @request.json`.

All examples assume the proxy is running at `http://127.0.0.1:4000/v1` and the
master key is the default `sk-local-litellm`. Change the key if you changed
`LITELLM_MASTER_KEY` in `.env`.
