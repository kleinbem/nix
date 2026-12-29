variable "cloudflare_api_token" {
  type        = string
  description = "Cloudflare API Token with Zero Trust and DNS permissions"
  sensitive   = true
}

variable "cloudflare_account_id" {
  type        = string
  description = "Cloudflare Account ID"
  sensitive   = true
}

variable "cloudflare_pages_deploy_token" {
  type        = string
  sensitive   = true
  description = "Narrowly-scoped (Account: Workers Scripts: Edit only) API token for kleinbem-site's CI to run `cf deploy`. The name predates the move from Pages to Workers. Deliberately separate from cloudflare_api_token — a leaked CI secret shouldn't be able to touch DNS/WAF/Zero Trust. Distributed as the CLOUDFLARE_PAGES_DEPLOY_TOKEN Actions secret via github-secrets.tf."
}

variable "cloudflare_tunnel_secret" {
  type        = string
  description = "A 32-byte base64-encoded secret key for the tunnel"
  sensitive   = true
}

# --- GitHub (secret distribution only; repo config lives in github-config) ---

variable "github_app_id" {
  type        = string
  sensitive   = true
  description = "GitHub App ID. The github provider here authenticates as this App (app_auth in main.tf), and it is distributed as the APP_ID Actions secret so workflows mint short-lived installation tokens. Repository permissions the App needs: Secrets R/W, Dependabot secrets R/W, Variables R/W (this root), Contents R/W + Pull requests R/W (workflows), Metadata R. Its installation must cover every repo in github-secrets.tf, nixpkgs-review-gha included."
}

variable "github_app_private_key" {
  type        = string
  sensitive   = true
  description = "GitHub App private key (PEM), distributed as the APP_PRIVATE_KEY Actions secret. Used by actions/create-github-app-token to mint installation tokens at workflow runtime."
}

variable "github_app_installation_id" {
  type        = string
  sensitive   = true
  description = "Installation ID of the GitHub App on the kleinbem account, distributed as the APP_INSTALLATION_ID Actions secret. github-config's tofu provider authenticates with `app_auth {}` (env: GITHUB_APP_ID / GITHUB_APP_INSTALLATION_ID / GITHUB_APP_PEM_FILE) instead of a PAT, and that path needs the installation ID explicitly."
}

variable "github_app_org_installation_id" {
  type        = string
  sensitive   = true
  description = "Installation ID of the same GitHub App on the kleinbem-dev organization. Used by the `org` provider alias (secrets of repos under the org) and distributed to github-config as APP_ORG_INSTALLATION_ID for its own `org` provider."
}

variable "attic_push_token" {
  type        = string
  sensitive   = true
  description = "Attic cache push token, distributed as the ATTIC_PUSH_TOKEN Actions secret."
}

variable "attic_pull_token" {
  type        = string
  sensitive   = true
  description = "Attic cache pull-only token (sub github-ci-pull), distributed as the ATTIC_PULL_TOKEN Actions secret for CI jobs that only read the cache."
}

variable "cachix_auth_token" {
  type        = string
  sensitive   = true
  default     = ""
  description = "Write token scoped to the public kleinbem-nixpkgs-review Cachix cache (Cachix-managed signing, separate from the kleinbem cache), distributed as nixpkgs-review-gha's CACHIX_AUTH_TOKEN Actions secret. Empty = not distributed."
}

variable "r2_budget_token" {
  type        = string
  sensitive   = true
  default     = ""
  description = "Token of the R2 budget watchdog (Account Analytics Read + Workers R2 Storage Write), minted in r2-tokens/ and synced into infra/terraform.yaml; kleinbem/nix's R2_BUDGET_TOKEN. Empty = not distributed."
}

variable "public_cache_access_key_id" {
  type        = string
  sensitive   = true
  default     = ""
  description = "S3 access key id for the public cache bucket (kleinbem-cache), minted in r2-tokens/ and synced into infra/terraform.yaml. Empty = not distributed."
}

variable "public_cache_secret_access_key" {
  type        = string
  sensitive   = true
  default     = ""
  description = "S3 secret access key for the public cache bucket (kleinbem-cache), minted in r2-tokens/ and synced into infra/terraform.yaml. Empty = not distributed."
}

variable "public_cache_signing_key" {
  type        = string
  sensitive   = true
  default     = ""
  description = "Nix signing key of cache.kleinbem.dev (`nix key generate-secret --key-name cache.kleinbem.dev-1`), in infra/terraform.yaml. Empty = not distributed."
}

variable "netbird_setup_key" {
  type        = string
  sensitive   = true
  description = "NetBird setup key, distributed as the NETBIRD_SETUP_KEY Actions secret. Used by hosted CI runners to bring up the NetBird WireGuard tunnel and push large NARs to Attic without hitting Cloudflare's 100 MiB upload limit. Being retired in favour of netbird_setup_key_ephemeral (kept as a fallback until CI is confirmed green on the ephemeral key)."
}

variable "netbird_setup_key_ephemeral" {
  type        = string
  sensitive   = true
  default     = ""
  description = "EPHEMERAL NetBird setup key (peers auto-deleted ~10 min after going offline), distributed as the NETBIRD_SETUP_KEY_EPHEMERAL Actions secret. Minted by infra/netbird/ (setup-keys.tf) and fanned here via sops. CI workflows prefer it over netbird_setup_key so one-shot runners stop accumulating against the peer cap. Empty default keeps apply working before the key is minted."
}

variable "ntfy_alert_topic" {
  type        = string
  sensitive   = true
  default     = ""
  description = "Secret ntfy topic name (sops: nix/shared.yaml ntfy_alert_topic), distributed as the NTFY_ALERT_TOPIC Actions secret. The fleet's single human-facing alert topic: CI posts failure alerts to it, and hosts post backup failure/staleness alerts to it (nix-config modules/nixos/backup.nix). CI example: build-all's blocking container-factory eval — typically an insecure re-ack after a nixpkgs bump. Deliberately separate from ntfy_deploy_topic: that one is machine-consumed (any message triggers host upgrade polls), this one is for a human's phone. Empty default keeps apply working before the topic is minted (alert steps in CI skip when the secret is empty)."
}

variable "ntfy_ci_token" {
  type        = string
  sensitive   = true
  default     = ""
  description = "ntfy access token for CI (sops: nix/shared.yaml ntfy_ci_token, a tk_… token owned by the `ci` ntfy user with write access to the deploy and alert topics), distributed as the NTFY_CI_TOKEN Actions secret. Required once ntfy.kleinbem.dev runs with auth-default-access = deny-all (nix-presets ntfy.secretsFile); CI's curl steps send it as a bearer token when non-empty. Empty default keeps apply working before the token exists."
}

variable "ntfy_deploy_topic" {
  type        = string
  sensitive   = true
  default     = ""
  description = "Secret ntfy topic name (sops: ntfy_deploy_topic), distributed as the NTFY_DEPLOY_TOPIC Actions secret. promote-production publishes 'production → SHA' to it after advancing the tag; hosts running my.deploy.autoUpgrade.ntfy long-poll it and upgrade immediately. The unguessable name is the access control on the public ntfy.kleinbem.dev vhost. Empty default keeps apply working before the topic is minted (the publish step in CI skips when the secret is empty)."
}

# --- Google Cloud (currently: Gemini API keys for AI personas only) ---

variable "google_service_account_key" {
  type        = string
  sensitive   = true
  description = "Base64-encoded JSON key for the terraform-google service account (project kleinbem-ai; roles/browser, roles/serviceusage.apiKeysAdmin and roles/serviceusage.serviceUsageAdmin, the last for google_project_service). Bootstrap credential — created manually via gcloud (2026-08-07), not itself Terraform-managed, same as cloudflare_api_token."
}

variable "r2_state_access_key_id" {
  type        = string
  sensitive   = true
  description = "Cloudflare R2 access key ID for state backend"
}

variable "r2_state_secret_access_key" {
  type        = string
  sensitive   = true
  description = "Cloudflare R2 secret access key for state backend"
}

variable "authentik_api_token" {
  type        = string
  sensitive   = true
  description = "Authentik bootstrap API token (akadmin) — same value NixOS's authentik.nix uses to bootstrap the instance (kleinbem-secrets/nix/per-container/authentik.yaml, AUTHENTIK_BOOTSTRAP_TOKEN). Bootstrap credential, not itself Terraform-managed."
}

variable "kleinbem_site_session_secret" {
  type        = string
  sensitive   = true
  default     = ""
  description = "Symmetric key kleinbem-site's own Pages Functions use to sign its session cookie after the OIDC exchange completes (kleinbem-secrets/infra/terraform.yaml). Generated with `openssl rand -hex 32` — unrelated to Authentik's own client_secret; kept separate so rotating one never invalidates the other. Empty default keeps apply working before the key is minted."
}

variable "kleinbem_auth_google_client_id" {
  type        = string
  sensitive   = true
  default     = ""
  description = "Reused, not new: the same Google OAuth 2.0 Web Client that kleinbem-auth's own Google sign-in used (kleinbem-secrets/nix/per-container/kleinbem-auth.yaml, google_client_id), confirmed live 2026-09-21 to still be a real, populated credential on core-pi. Wiring it into Authentik as a Source needs its own additional 'Authorized redirect URI' added on the SAME Google Cloud OAuth client (Authentik's callback path differs from better-auth's) — see authentik_source_oauth.google's callback_uri output for the exact value to add. Empty default keeps apply working before this variable's first real wiring."
}

variable "kleinbem_auth_google_client_secret" {
  type        = string
  sensitive   = true
  default     = ""
  description = "Paired with kleinbem_auth_google_client_id above — same reused Google OAuth client, same source file/key (google_client_secret)."
}

# github-config's read-only plan credentials (PLAN_* secrets, github-secrets.tf).
# All empty = not distributed yet. The App is made by hand; the R2 pair comes
# from r2-tokens/ via sync-secrets.sh. All live in infra/terraform.yaml.
variable "github_plan_app_id" {
  type        = string
  sensitive   = true
  default     = ""
  description = "Read-only GitHub App (kleinbem-plan) id, distributed as PLAN_APP_ID."
}

variable "github_plan_app_installation_id" {
  type        = string
  sensitive   = true
  default     = ""
  description = "kleinbem-plan's installation id on the kleinbem account (PLAN_APP_INSTALLATION_ID)."
}

variable "github_plan_app_org_installation_id" {
  type        = string
  sensitive   = true
  default     = ""
  description = "kleinbem-plan's installation id on the kleinbem-dev org (PLAN_APP_ORG_INSTALLATION_ID)."
}

variable "github_plan_app_private_key" {
  type        = string
  sensitive   = true
  default     = ""
  description = "kleinbem-plan's private key (PEM), distributed as PLAN_APP_PRIVATE_KEY."
}

variable "github_config_plan_r2_access_key_id" {
  type        = string
  sensitive   = true
  default     = ""
  description = "Read-only R2 access key id on kleinbem-tofu-state (r2-tokens/github-config-plan.tf), distributed as PLAN_R2_ACCESS_KEY_ID."
}

variable "github_config_plan_r2_secret_access_key" {
  type        = string
  sensitive   = true
  default     = ""
  description = "Read-only R2 secret access key on kleinbem-tofu-state, distributed as PLAN_R2_SECRET_ACCESS_KEY."
}

variable "revue_webhook_secret" {
  type        = string
  sensitive   = true
  default     = ""
  description = "HMAC-SHA256 secret for Revue's GitHub webhooks (kleinbem-secrets/nix/per-host/nixos-nvme.yaml, revue_webhook_secret). Empty = webhooks not provisioned."
}

# Optional tokens for kleinbem-site's sync-profiles.yaml workflow (infra/terraform.yaml).
# Empty = secret not distributed; workflow skips that platform cleanly.
variable "kleinbem_site_hf_cards_token" {
  type        = string
  sensitive   = true
  default     = ""
  description = "Fine-grained Hugging Face token (repo-write on kleinbem/*) distributed as kleinbem-site's HF_CARDS_TOKEN Actions secret. Empty = not distributed."
}

variable "kleinbem_site_gh_profile_token" {
  type        = string
  sensitive   = true
  default     = ""
  description = "Narrow GitHub PAT (user profile write) distributed as kleinbem-site's GH_PROFILE_TOKEN Actions secret for /user bio/social sync. Empty = not distributed."
}

variable "kleinbem_site_devto_api_key" {
  type        = string
  sensitive   = true
  default     = ""
  description = "DEV.to (Forem) API key distributed as kleinbem-site's DEVTO_API_KEY Actions secret for canonical blog syndication. Empty = not distributed."
}

variable "kleinbem_site_studio_agent_token" {
  type        = string
  sensitive   = true
  default     = ""
  description = "Bearer token for Brand Studio's agent API on kleinbem-site (file drafts and sync reports, never approve), generated by tools/tf-apply.sh into infra/terraform.yaml. Distributed as the STUDIO_AGENT_TOKEN Actions secret, which CI also uploads to the Worker. Empty = not distributed."
}
