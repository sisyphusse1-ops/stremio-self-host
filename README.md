# Stremio Self-Host Stack

Self-host a Stremio scraping + debrid stack on any Linux box. Free tier of TorBox + Cloudflare-friendly torrent indexers + iOS-compatible HTTPS via Tailscale Funnel. No domain needed.

**What you get:**
- 100+ stream results per movie, debrid-cached for instant playback
- Works on iOS Stremio (TLS-required) without a paid VPS or domain
- One Tailscale account, one VM, three Docker containers
- TorBox free tier covers casual viewing

## Stack

| Service | Role |
|---|---|
| `g0ldyy/comet` | Stremio addon, FastAPI :8000 |
| `lscr.io/linuxserver/jackett` | Torrent indexer aggregator :9117 |
| `flaresolverr/flaresolverr` | Cloudflare challenge solver |
| `postgres:16-alpine` | Comet state store |

## Quick start

```bash
git clone https://github.com/sisyphusse1-ops/stremio-self-host.git
cd stremio-self-host
cp .env.example .env
# fill in JACKETT_API_KEY (after first launch) + TORBOX_API_KEY
docker compose up -d
```

Then:

1. Hit `http://localhost:9117` once to grab Jackett's API key, paste into `.env`, restart.
2. Generate the Comet manifest URL — see [`scripts/build-manifest.sh`](scripts/build-manifest.sh).
3. Tunnel HTTPS for iOS — see [`docs/ios-tailscale-funnel.md`](docs/ios-tailscale-funnel.md).

Tested on Ubuntu 24.04 (AWS t3.medium), Debian 12, Raspberry Pi 5.

## Why this exists

Stremio's stock torrent addon is rate-limited and gives you 0–5 results. Self-hosted Comet hits 13 indexers via Jackett, routes through TorBox debrid for cached instant playback, and returns 100+ results per movie.

The trick is making it work on iOS Stremio, which only accepts HTTPS manifest URLs. Most "self-host Stremio" guides assume you have a domain + Cloudflare Tunnel + nginx. This repo uses Tailscale Funnel — free `*.ts.net` HTTPS cert, no domain, no nginx.

## What you'll need

| Thing | Free? | Notes |
|---|---|---|
| TorBox account | Yes | [Sign up here](https://torbox.app/subscription?referral=59f9a3e7-04f8-457e-b8c2-ae66df1d3ae2) — free tier exists, paid plans include the cached library |
| Tailscale account | Yes | For HTTPS via Funnel |
| Linux box | Depends | Any 1-vCPU, 1 GB RAM box works. AWS free tier or your home server. |
| Docker + Compose | Yes | Standard install |

## Comet 2.x padding bug — solved here

iOS Stremio strips trailing `=` from base64-encoded URLs. Comet's config-decoder fails silently and falls back to default config = 0 results. This repo includes a 1-line patch in [`comet-patches/config_validation.py`](comet-patches/config_validation.py) that auto-restores missing padding. Volume-mounted into the container so it survives image upgrades.

## Cost

The whole stack runs on a $4/mo box (Hetzner) or AWS t3.micro free tier. TorBox free tier handles casual viewing — heavy users want their $3/mo plan.

## License

MIT. Use it, fork it, ship it.

## Credits

- [Comet](https://github.com/g0ldyy/comet) — g0ldyy
- [Jackett](https://github.com/Jackett/Jackett)
- [FlareSolverr](https://github.com/FlareSolverr/FlareSolverr)
- [Tailscale](https://tailscale.com/)
