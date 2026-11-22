<div align="center">

# ⚡ LiteLLM Gemini Free Cascade

**A high-availability, zero-cost LLM gateway built on LiteLLM. Unifies 24 Gemini deployments across 6 Google Cloud projects into a single, bulletproof OpenAI-compatible API.**

[![Python](https://img.shields.io/badge/Python-3.10%2B-blue?style=flat-square&logo=python&logoColor=white)](https://python.org)
[![LiteLLM](https://img.shields.io/badge/Engine-LiteLLM%20Proxy-hexcolor?style=flat-square&color=22c55e&logo=fastapi)](https://github.com/BerriAI/litellm)
[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Linux%20%7C%20macOS-informational?style=flat-square)](https://github.com/wwewtech/litellm-gemini-cascade)
[![License](https://img.shields.io/badge/License-MIT-yellow?style=flat-square)](LICENSE)
[![Status](https://img.shields.io/badge/Status-Active%20%2F%20Production--Ready-success?style=flat-square)](#)

</div>

---

## 📌 Overview

**LiteLLM Gemini Free Cascade** abstracts Google AI Studio's free-tier rate limits (RPM/RPD) behind a intelligent local proxy (`http://127.0.0.1:4000/v1`). Clients like **OpenCode**, **Cursor**, **Claude Code**, or custom AI agents communicate with a single model alias (`gemini-free-cascade`), while the proxy autonomously manages model tiers, key load-balancing, pre-call quota enforcement, in-memory caching, and seamless failovers.

```
Client Request (OpenCode / Cursor / API)
                │
                ▼
┌──────────────────────────────────────────────┐
│       LiteLLM Proxy (127.0.0.1:4000)         │
│  ┌────────────────────────────────────────┐  │
│  │ 1. Local In-Memory Cache (<20ms hit)   │  │
│  └───────────────────┬────────────────────┘  │
│                      │ miss                  │
│  ┌───────────────────▼────────────────────┐  │
│  │ 2. Pre-Call Rate Limit Check (RPD/RPM) │  │
│  └───────────────────┬────────────────────┘  │
│                      │ OK                    │
│  ┌───────────────────▼────────────────────┐  │
│  │ 3. 4-Tier Smart Cascade Router         │  │
│  └────────────────────────────────────────┘  │
└──────────────────────┬───────────────────────┘
                       │
      ┌────────────────┼────────────────┬────────────────┐
      │ Tier 1 (1–6)   │ Tier 2 (7–12)  │ Tier 3 (13–18) │ Tier 4 (19–24)
      ▼                ▼                ▼                ▼
┌────────────┐   ┌────────────┐   ┌────────────┐   ┌────────────┐
│ Gemini 4   │   │ Gemini 3.8 │   │ Gemini 3.6 │   │ Gemini 3.5 │
│ Hydrogen   │──>│ Flash      │──>│ Flash      │──>│ Flash-Lite │
│ (120 RPD)  │   │ (120 RPD)  │   │ (120 RPD)  │   │ (3000 RPD) │
└────────────┘   └────────────┘   └────────────┘   └────────────┘
```

---

## 📐 Architecture & Cascade Tiers

Requests are automatically routed in priority order (`order` 1 to 24). Within each tier, requests are balanced across 6 distinct API keys using `simple-shuffle`:

| Tier | Priority | Model | Active Keys | Per-Key Quota | Aggregate Capacity | Timeout | Cooldown |
| :--- | :---: | :--- | :---: | :--- | :--- | :---: | :---: |
| **Tier 1** | `1 – 6` | `gemini/gemini-4-hydrogen` | 6 | 5 RPM / 250k TPM / 20 RPD | **30 RPM / 120 RPD** | 30s | 60s |
| **Tier 2** | `7 – 12` | `gemini/gemini-3.8-flash` | 6 | 5 RPM / 250k TPM / 20 RPD | **30 RPM / 120 RPD** | 30s | 120s |
| **Tier 3** | `13 – 18` | `gemini/gemini-3.6-flash` | 6 | 5 RPM / 250k TPM / 20 RPD | **30 RPM / 120 RPD** | 60s | 120s |
| **Tier 4** | `19 – 24` | `gemini/gemini-3.5-flash-lite` | 6 | 10 RPM / 250k TPM / 500 RPD | **60 RPM / 3000 RPD** | 60s | 120s |

- **Daily Total Capacity:** **3,360 requests / day** (360 top-tier reasoning calls + 3,000 Flash-Lite calls).
- **Peak Aggregate Throughput:** Up to **150 RPM**.
- **Daily Quota Reset:** `08:00` UTC daily.

---

## 🔥 Key Technical Highlights

- ⚡ **Pre-Call Quota Guard (`enforce_model_rate_limits`)**: Tracks RPM and RPD counters *before* making network calls to Google, avoiding unnecessary 429 errors and latency penalties.
- 🛡️ **Adaptive Retry & Failover Policy**:
  - `num_retries: 2` with granular error mapping:
    - `RateLimitErrorRetries: 3`
    - `TimeoutErrorRetries: 2`
    - `InternalServerErrorRetries: 2`
    - `ServiceUnavailableErrorRetries: 2`
  - `allowed_fails: 2` before temporarily marking a deployment unhealthy.
- 🚀 **In-Memory Caching**: Identical prompts return in **<20ms** without consuming API quota (`ttl: 3600`s).
- 🧹 **Self-Cleaning Log Management**: `start-litellm.ps1` automatically rotates logs when `litellm.log` exceeds 5MB. Forced offline model cost mapping (`LITELLM_LOCAL_MODEL_COST_MAP=True`) guarantees sub-second proxy startup.
- 🔍 **Automated Diagnostics**: `verify-litellm.ps1` scans `.env`, checks upstream Google API access for each key, verifies registered deployments, and executes a real completion test.

---

## 🛠️ Quick Start (Windows)

### 1. Prerequisites & Virtual Environment

```powershell
# Clone repo
git clone https://github.com/wwewtech/litellm-gemini-cascade.git
cd litellm-gemini-cascade

# Setup virtual environment and install dependencies
python -m venv .venv
.\.venv\Scripts\pip install "litellm[proxy]"
```

### 2. Configure Environment

Copy `.env.example` to `.env` and insert your Google AI Studio API keys:

```powershell
Copy-Item .env.example .env
```

Edit `.env`:
```env
GEMINI_API_KEY_1=AQ.Ab8RN6...
GEMINI_API_KEY_2=AQ.Ab8RN6...
GEMINI_API_KEY_3=AQ.Ab8RN6...
GEMINI_API_KEY_4=AQ.Ab8RN6...
GEMINI_API_KEY_5=AQ.Ab8RN6...
GEMINI_API_KEY_6=AQ.Ab8RN6...

LITELLM_MASTER_KEY=sk-local-litellm
```

### 3. Launch & Verify Proxy

```powershell
# Start / Restart proxy
powershell -ExecutionPolicy Bypass -File .\restart-litellm.ps1

# Run diagnostic verification
powershell -ExecutionPolicy Bypass -File .\verify-litellm.ps1
```

*(Optional)* Install Windows Autostart task (starts hidden on user login):
```powershell
powershell -ExecutionPolicy Bypass -File .\install-autostart.ps1
```

---

## 💻 Client Integration Examples

### OpenCode (`opencode.jsonc`)

```jsonc
{
  "model": "litellm/gemini-free-cascade",
  "provider": {
    "litellm": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "LiteLLM (Gemini Free Cascade)",
      "options": {
        "baseURL": "http://127.0.0.1:4000/v1",
        "apiKey": "sk-local-litellm"
      },
      "models": {
        "gemini-free-cascade": {
          "name": "Gemini Cascade (Hydrogen → 3.8 → 3.6 → Flash-Lite)"
        }
      }
    }
  }
}
```

### Python (`openai` SDK)

```python
from openai import OpenAI

client = OpenAI(
    base_url="http://127.0.0.1:4000/v1",
    api_key="sk-local-litellm"
)

response = client.chat.completions.create(
    model="gemini-free-cascade",
    messages=[{"role": "user", "content": "Write a quick Rust function to reverse a string."}],
)

print(response.choices[0].message.content)
```

### cURL Test

```bash
curl http://127.0.0.1:4000/v1/chat/completions \
  -H "Authorization: Bearer sk-local-litellm" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gemini-free-cascade",
    "messages": [{"role": "user", "content": "Ping"}]
  }'
```

---

## 📂 Project Structure

```
.
├── .env.example          # Template for Gemini API keys
├── .gitignore            # Excludes secrets, logs, and venv
├── README.md             # Project documentation
├── config.yaml           # LiteLLM 24-deployment cascade configuration
├── install-autostart.ps1 # Installs Windows startup script
├── restart-litellm.ps1   # Kills existing proxy and starts fresh process
├── start-litellm.ps1     # Core launcher with environment loading & log rotation
├── test-request.json     # Sample API payload for manual testing
└── verify-litellm.ps1    # Automated health checker & integration tester
```

---

## ❓ Troubleshooting & FAQ

<details>
<summary><b>400 FAILED_PRECONDITION: User location is not supported</b></summary>

Google Gemini API restricts access in certain countries or datacenter IP blocks. If your egress IP (VPN/Proxy) changes to an unsupported region, Gemini will return a 400 error. Switch your node/VPN to US, DE, NL, FI, JP, or SG, then run `.\verify-litellm.ps1`.
</details>

<details>
<summary><b>How do I add more API keys?</b></summary>

1. Add `GEMINI_API_KEY_7`, `GEMINI_API_KEY_8`... to `.env`.
2. Duplicate tier blocks in `config.yaml` with corresponding `api_key: os.environ/GEMINI_API_KEY_N` and order sequence.
3. Run `.\restart-litellm.ps1`. `verify-litellm.ps1` will automatically detect all new keys.
</details>

---

## 📄 License

Distributed under the [MIT License](LICENSE). Built for developers seeking reliable, zero-cost AI agent infrastructure.
