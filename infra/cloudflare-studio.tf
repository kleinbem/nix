# Brand Studio: the private /studio area of kleinbem-site keeps its draft
# queue, checklist state and sync reports in this D1 database.
# The root's token needs "Account -> D1 -> Edit".
resource "cloudflare_d1_database" "kleinbem_site_studio" {
  account_id            = var.cloudflare_account_id
  name                  = "kleinbem-site-studio"
  primary_location_hint = "weur"

  lifecycle {
    prevent_destroy = true
  }
}

# Not secret. kleinbem-site's cloudflare.config.ts binds the database only
# when this variable is set, so the Worker deploys with or without it.
resource "github_actions_variable" "kleinbem_site_studio_d1" {
  repository    = "kleinbem-site"
  variable_name = "STUDIO_D1_DATABASE_ID"
  value         = cloudflare_d1_database.kleinbem_site_studio.id
}

output "kleinbem_site_studio_d1_database_id" {
  value = cloudflare_d1_database.kleinbem_site_studio.id
}
