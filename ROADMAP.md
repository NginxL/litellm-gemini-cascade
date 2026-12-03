# Roadmap

## Done

- [x] Four-tier cascade with cache, quota guard, retries, and cooldowns
- [x] Single-key default plus optional multi-key generator
- [x] Docker Compose setup with a multi-key override
- [x] Unit tests, Docker build validation, workflow lint, and secret scanning
- [x] Examples, Linux systemd unit, and community health files

## Next

- [ ] Per-client virtual keys and budgets
- [ ] Prometheus metrics and request tracing
- [ ] Native Linux/macOS start/stop scripts
- [ ] Model auto-discovery from the Gemini API
- [ ] Admin UI recipe and reverse-proxy deployment guide

## Ideas

- [ ] Benchmark suite comparing tier latency and success rates
- [ ] Optional Redis-backed cache and rate limits for multi-instance setups
- [ ] Config profiles for different free-tier quota layouts
