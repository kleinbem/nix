# Turnstile bot protection for kleinbem-site's contact form. The secret goes
# to kleinbem-site's CI via github-secrets.tf, which uploads it to the Worker.
# The root's token needs "Account -> Turnstile -> Edit".
resource "cloudflare_turnstile_widget" "kleinbem_site" {
  account_id = var.cloudflare_account_id
  name       = "kleinbem-site"
  mode       = "managed"
  domains = [
    local.primary_domain,
    "www.${local.primary_domain}",
  ]
}

output "turnstile_site_key" {
  description = "Turnstile sitekey — not a secret, safe to embed client-side."
  value       = cloudflare_turnstile_widget.kleinbem_site.id
}

output "turnstile_secret_key" {
  description = "Turnstile secret key — sensitive. github-secrets.tf sends it to kleinbem-site's TURNSTILE_SECRET_KEY Actions secret; read it with `tofu output -raw turnstile_secret_key` only to debug — never paste it into chat or commit it."
  value       = cloudflare_turnstile_widget.kleinbem_site.secret
  sensitive   = true
}
