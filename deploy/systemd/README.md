# Linux systemd example

This example runs the proxy from `/opt/litellm-gemini-cascade` as a dedicated
`litellm` user, binds it to `127.0.0.1:4000`, and restarts it on failure. Adjust
the user and paths if your layout differs.

## Install

```bash
sudo useradd --system --create-home \
  --home-dir /opt/litellm-gemini-cascade \
  --shell /usr/sbin/nologin litellm

sudo -u litellm git clone \
  https://github.com/wwewtech/litellm-gemini-cascade.git \
  /opt/litellm-gemini-cascade

cd /opt/litellm-gemini-cascade
sudo -u litellm python3 -m venv .venv
sudo -u litellm .venv/bin/pip install --upgrade pip
sudo -u litellm .venv/bin/pip install -r requirements.txt

sudo -u litellm cp .env.example .env
sudo -u litellm chmod 600 .env
sudo -u litellm nano .env
```

Set `GEMINI_API_KEY_1` and `LITELLM_MASTER_KEY` in `.env`. Use plain
`KEY=value` lines; systemd `EnvironmentFile` does not support `export`.

```bash
sudo cp deploy/systemd/litellm-gemini-cascade.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now litellm-gemini-cascade
sudo systemctl status litellm-gemini-cascade
```

Verify the proxy:

```bash
curl http://127.0.0.1:4000/v1/chat/completions \
  -H "Authorization: Bearer sk-local-litellm" \
  -H "Content-Type: application/json" \
  -d '{"model":"gemini-free-cascade","messages":[{"role":"user","content":"Ping"}]}'
```

Logs go to the journal:

```bash
sudo journalctl -u litellm-gemini-cascade -f
```

## Configuration

The unit uses `config.yaml`. After editing it, restart the service:

```bash
sudo systemctl restart litellm-gemini-cascade
```

For optional multi-key mode, generate `config.generated.yaml` and point
`ExecStart` at it with a systemd drop-in:

```bash
sudo -u litellm .venv/bin/python generate_config.py --keys auto
sudo systemctl edit litellm-gemini-cascade
```

```ini
[Service]
ExecStart=
ExecStart=/opt/litellm-gemini-cascade/.venv/bin/litellm --config /opt/litellm-gemini-cascade/config.generated.yaml --host 127.0.0.1 --port 4000
```

Then reload and restart:

```bash
sudo systemctl daemon-reload
sudo systemctl restart litellm-gemini-cascade
```

## Notes

- The service binds to localhost only. Put a reverse proxy in front of it if
  remote clients need access.
- The unit uses `ProtectSystem=strict` and allows writes only under
  `/opt/litellm-gemini-cascade`.
- If you change the install path, update `WorkingDirectory`, `EnvironmentFile`,
  `ExecStart`, and `ReadWritePaths` together.
