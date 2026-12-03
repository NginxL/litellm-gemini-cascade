# Security Policy

## Supported versions

| Version | Supported |
| --- | --- |
| `1.x` | Yes |
| `< 1.0` | No |

## Reporting a vulnerability

Please use GitHub's private vulnerability reporting:

1. Open the repository's **Security** tab.
2. Click **Report a vulnerability**.
3. Include the affected version or commit, a minimal reproduction, impact, and
   any suggested fix.

If the **Report a vulnerability** button is not available (for example, in a private fork), open a minimal issue asking for a private contact channel. Do not include exploit details in the issue.

Do not open a public issue with a security problem and its details.

## Scope

Useful reports include:

- Secret leakage in scripts, logs, docs, or generated files.
- Authentication or authorization bypasses in the proxy setup.
- Command injection or unsafe path handling in the PowerShell or Python scripts.
- Unsafe defaults that expose the proxy beyond localhost.
- Vulnerable dependencies reachable from this project.

## Security model

This is a **local, single-user BYOK proxy**, not a multi-tenant gateway.

- The proxy binds to `127.0.0.1` by default.
- `.env` is gitignored and should never be committed or shared.
- The master key is a local access control, not a replacement for OS-level
  isolation.
- Logs can contain prompts and completions; redact them before sharing.
- Docker publishes the port on `127.0.0.1` only, runs as a non-root user, drops
  Linux capabilities, and enables `no-new-privileges`.

## If you expose the proxy

Do not bind it to `0.0.0.0` or a public interface without:

- a TLS-terminating reverse proxy,
- per-client authentication and budgets,
- network-level access controls,
- log redaction and monitoring.

## Safe defaults checklist

- [ ] `.env` contains real keys and is not tracked by git.
- [ ] `LITELLM_MASTER_KEY` is changed from the example value.
- [ ] The proxy listens on `127.0.0.1`.
- [ ] Logs and backups are not attached to public issues.
- [ ] Dependencies are updated through Dependabot and CI.
