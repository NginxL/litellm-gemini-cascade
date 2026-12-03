# syntax=docker/dockerfile:1

FROM python:3.12-slim

LABEL org.opencontainers.image.title="LiteLLM Gemini Cascade" \
      org.opencontainers.image.description="OpenAI-compatible Gemini proxy with four-tier failover" \
      org.opencontainers.image.source="https://github.com/wwewtech/litellm-gemini-cascade" \
      org.opencontainers.image.licenses="MIT"

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    LITELLM_LOCAL_MODEL_COST_MAP=True

WORKDIR /app

COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt

COPY config.yaml ./
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh

RUN chmod +x /usr/local/bin/docker-entrypoint.sh \
    && groupadd --gid 10001 litellm \
    && useradd --create-home --uid 10001 --gid 10001 --no-log-init litellm \
    && chown -R litellm:litellm /app

USER 10001:10001

EXPOSE 4000

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:4000/health/liveliness', timeout=3)"]

ENTRYPOINT ["docker-entrypoint.sh"]
