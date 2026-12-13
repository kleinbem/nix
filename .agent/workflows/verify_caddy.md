---
description: Verify Caddy service and dashboard accessibility
---

Caddy runs as a container on core-pi (the `cache` host in `nix-config/inventory.nix`).
Commands run from `nix/` on the workstation.

1. Deploy the change. Caddy is excluded from the nightly container update, so pull its new
   closure by hand once CI has published the manifest:
   - host config: `just apply core-pi`
   - Caddy itself: `just in nix-config containers::update caddy core-pi`. This restarts Caddy
     and briefly drops every route, so skip it when the change didn't touch Caddy.

2. Check the container there:
   `just in nix-config containers::status caddy core-pi`

3. Check the dashboard route and its certificate (IP and domain from `network.nodes.caddy`
   and `network.nodes.dashboard` in `inventory.nix`; `dashboard` uses `publicCert = true` and
   `auth = false` on Caddy, while `tls internal` vhosts need `--cacert ~/.pki/caddy-root.crt`).
   Stop at Caddy's direct response without `-L` (`200` for the dashboard, or `302`/`303` with `Location: https://auth.kleinbem.dev...` for a forward-auth vhost):
   `ssh core-pi 'code=$(curl -sS -o /dev/null -w "%{http_code}" --resolve home.kleinbem.dev:443:10.85.48.107 https://home.kleinbem.dev) && echo "HTTP $code" && [ "$code" = 200 ]'`

4. On failure, read Caddy's own journal (forwarded to the host), and the container unit's for
   errors before Caddy started:
   `ssh core-pi journalctl -D /var/log/containers/caddy -u caddy.service -n 50 --no-pager`
   `ssh core-pi journalctl -u container@caddy.service -n 50 --no-pager`

`just in nix-config nixos::verify-caddy` probes only the Caddy IP and its diagnostics read the
local host, so run it on core-pi itself.
