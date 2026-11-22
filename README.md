# LiteLLM Gemini Free Cascade

Local OpenAI-compatible proxy built on **LiteLLM** exposing a single virtual model alias (`gemini-free-cascade`) backed by a 24-deployment, 4-tier Gemini free-tier cascade across 6 Google Cloud projects.

## Architecture & Cascade Tiers

All requests target a single endpoint (`http://127.0.0.1:4000/v1`) and model (`gemini-free-cascade`). LiteLLM automatically routes through tiers in priority order using `simple-shuffle` within each tier, pre-call rate-limit enforcement, automatic retries, and deployment cooldowns:

| Order | Tier / Model | Keys | Per-Key Limits | Aggregate Pool | Timeout | Cooldown |
|---|---|---|---|---|---|---|
| 1–6 | `gemini/gemini-4-hydrogen` | 6 | 5 RPM / 250k TPM / 20 RPD | 30 RPM / 120 RPD | 30s | 60s |
| 7–12 | `gemini/gemini-3.8-flash` | 6 | 5 RPM / 250k TPM / 20 RPD | 30 RPM / 120 RPD | 30s | 120s |
| 13–18 | `gemini/gemini-3.6-flash` | 6 | 5 RPM / 250k TPM / 20 RPD | 30 RPM / 120 RPD | 60s | 120s |
| 19–24 | `gemini/gemini-3.5-flash-lite` | 6 | 10 RPM / 250k TPM / 500 RPD | 60 RPM / 3000 RPD | 60s | 120s |

**Total daily capacity:** ~3,360 requests/day (360 high-tier requests + 3,000 Flash-Lite fallback requests), up to 150 aggregate RPM. Daily quotas reset at `08:00` UTC (midnight PT).

## Key Features

- **Pre-call RPD/RPM/TPM Enforcement**: `enforce_model_rate_limits` checks deployment quotas before sending upstream requests, avoiding wasted 429 round-trips.
- **Smart Retries & Failover**: `num_retries: 2` with granular `retry_policy` (`RateLimitErrorRetries: 3`, `TimeoutErrorRetries: 2`, `InternalServerErrorRetries: 2`, `ServiceUnavailableErrorRetries: 2`) and `allowed_fails: 2`.
- **In-Memory Response & Prompt Caching**: Local response cache (`ttl: 3600`s) plus `prompt_caching` pre-call check for repeated prompts and agent prefixes.
- **Automatic Log Rotation**: `start-litellm.ps1` rotates `litellm.log` to `litellm.log.prev` once it exceeds 5 MB and enforces offline local cost-map resolution (`LITELLM_LOCAL_MODEL_COST_MAP=True`) for fast startup.
- **Dynamic Key Verification**: `verify-litellm.ps1` auto-discovers all `GEMINI_API_KEY_*` entries in `.env`, checks API health, reports registered deployments, and verifies end-to-end cascade routing (`x-litellm-model-name`).

## Setup (Windows)

1. **Create a Python virtual environment and install LiteLLM Proxy:**
   ```powershell
   python -m venv .venv
   .\.venv\Scripts\pip install "litellm[proxy]"
   ```

2. **Configure API keys:**
   ```powershell
   Copy-Item .env.example .env
   ```
   Fill in `GEMINI_API_KEY_1` .. `GEMINI_API_KEY_6` (from separate Google AI Studio / Google Cloud projects) and `LITELLM_MASTER_KEY`.

3. **Start or restart the proxy:**
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\restart-litellm.ps1
   ```

4. **Verify keys and cascade:**
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\verify-litellm.ps1
   ```

5. **(Optional) Install Windows Startup autostart:**
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\install-autostart.ps1
   ```

## Client Configuration (OpenCode)

Configure `opencode.jsonc` to point to the local proxy:

```jsonc
{
  "model": "litellm/gemini-free-cascade",
  "provider": {
    "litellm": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "LiteLLM (Gemini free cascade)",
      "options": {
        "baseURL": "http://127.0.0.1:4000/v1",
        "apiKey": "sk-local-litellm"
      },
      "models": {
        "gemini-free-cascade": {
          "name": "Gemini Free: Hydrogen -> 3.8 -> 3.6 -> Flash-Lite"
        }
      }
    }
  }
}
```
