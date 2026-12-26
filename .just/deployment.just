import 'common.just'

set working-directory := ".."

# --- Cross-cutting deployment recipes ---
# Host-specific deploys live in nix-config/.just/deployment.just
# (e.g. `just in nix-config deployment::deploy-fleet`).

[group("Development")]
launch-dashboard:
    @echo "📊 Launching Local Dashboard..."
    @HOSTNAME=127.0.0.1 HOMEPAGE_CONFIG_DIR=$(pwd)/.dev-dashboard XDG_CACHE_HOME=$(pwd)/.dev-dashboard/cache PORT=8083 nix run nixpkgs#homepage-dashboard

[group("Cloudflare")]
[doc("Plan and apply the full infra/ OpenTofu root (Cloudflare, Authentik, GitHub, Google Cloud, Healthchecks)")]
[confirm("🚀 Plan and apply the full infra/ OpenTofu root (Cloudflare, Authentik, GitHub, Google Cloud, Healthchecks)?")]
deploy-cloudflare:
    @./tools/tf-apply.sh
