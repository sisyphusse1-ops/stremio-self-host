# iOS Stremio + Tailscale Funnel

iOS Stremio refuses HTTP addons. You need TLS — but you don't need a domain or paid VPS. Tailscale Funnel gives you a free `*.ts.net` HTTPS cert in 30 seconds.

## 1. Install Tailscale on the host running the stack

```bash
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up
```

Sign in with your tailnet account.

## 2. Enable HTTPS Certificates (one-time per tailnet)

In the Tailscale admin: https://login.tailscale.com/admin/dns → "HTTPS Certificates" → Enable.

## 3. Make Comet listen on 0.0.0.0

`compose.yml` already binds Comet to `${COMET_HOST}:${COMET_PORT}`. For Funnel, set:

```bash
# in .env
COMET_HOST=0.0.0.0
COMET_PORT=8000
```

Restart: `docker compose up -d comet`

This binds to all interfaces, but the host firewall (or AWS security group) should still block port 8000 publicly. The exposure is only via Tailscale-authenticated routes — Funnel adds its own auth-free public route on port 443.

## 4. Start Funnel

```bash
sudo tailscale funnel --bg --https=443 http://localhost:8000
```

`--bg` runs it as a service that survives reboots. Confirm:

```bash
sudo tailscale funnel status
```

You should see `https://<host>.<tailnet>.ts.net` mapped to `http://localhost:8000`.

## 5. Generate iOS-safe manifest URL

```bash
MANIFEST_SCHEME=https \
MANIFEST_HOST="<host>.<tailnet>.ts.net" \
./scripts/build-manifest.sh
```

The script outputs both a regular and an iOS-safe URL. iOS Stremio strips trailing `=` from base64 — the included Comet patch in `comet-patches/config_validation.py` auto-restores missing padding so both URLs work.

## 6. Install on iPhone/iPad

Open the `stremio://...` URL in Safari with Tailscale ON. Stremio will prompt to install. Accept.

## Common issues

- **"TLS connection failed" on iOS**: Cert hasn't propagated yet, wait ~60s and retry.
- **"Comet | ❌ OBSOLETE" name in manifest**: Your config schema is wrong (or padding was stripped without the patch). Check that `comet-patches/config_validation.py` is volume-mounted in `compose.yml`.
- **0 stream results**: Jackett indexers all 522'd, FlareSolverr down, or RTN filter too strict. Tail `docker compose logs comet --tail 50`.
- **Funnel claims port 443 in use**: Stop nginx/caddy first. Funnel must own 443 on this host.
