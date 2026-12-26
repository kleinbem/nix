# Minted Cloudflare tokens (OpenTofu)

- One bucket-scoped R2 token per fleet host for the backup engine's `r2`
  destination (`tokens.tf`).
- Caddy's DNS-01 token for core-pi (`acme-dns.tf`): DNS edit + zone read on
  kleinbem.dev only, written to `kleinbem-secrets/nix/per-host/core-pi.yaml`
  as `caddy_acme_cloudflare_token`. It gives mesh-only names such as
  `buzz.kleinbem.dev` publicly trusted certificates.

R2 tokens: Hosts come from `../backup-hosts.json` (`nix-config#backupHosts`:
every host that registers `my.backup.items`); each host's rclone config is
written to `kleinbem-secrets/nix/per-host/<host>.yaml` as
`backup_r2_rclone_config`.

Separate root on purpose: it holds the only token-minting credential
(`cloudflare_token_minter_token`, API Tokens: Edit = effectively account
admin), so the main `infra/` root never sees it. Every recipe here
(`init`, `plan`, `apply`, `sync`) decrypts it through `state-env.sh`.

## One-time bootstrap
1. Cloudflare dashboard → My Profile → API Tokens → Create Custom Token:
   permission **User → API Tokens → Edit** only; restrict *Client IP Address
   Filtering* to where you run tofu.
2. `sops kleinbem-secrets/infra/terraform.yaml` → `cloudflare_token_minter_token: <token>`.

## Use
```bash
nix shell nixpkgs#opentofu nixpkgs#sops nixpkgs#yq-go nixpkgs#jq
just apply    # plan + confirm + sync configs into kleinbem-secrets
```
Then push kleinbem-secrets; nix-config picks it up with its next lock bump.

Revoke a host: remove its backup items (or the host) in nix-config, then run
`ALLOW_DESTROY=1 just apply` (the apply guard blocks deletions unless
`ALLOW_DESTROY=1` is set; still review the plan and confirm before applying).
Fails closed: without the minter token nothing runs — it never plans to
destroy the existing tokens.
