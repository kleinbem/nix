# kleinbem-site is a Worker at www.kleinbem.dev; the apex carries the mail
# records and tunnel CNAME, so it only redirects. kleinbem-site's CI deploys
# the Worker (with its vars and secrets) using `cf deploy`; only the domain
# lives here, so the CI token needs no zone rights.

resource "cloudflare_workers_custom_domain" "kleinbem_site_www" {
  account_id = var.cloudflare_account_id
  zone_id    = data.cloudflare_zone.main.id
  hostname   = "www.${local.primary_domain}"
  service    = "kleinbem-site"
}

# The retired Pages project; removed once the Worker has served www for a while.
# tracking: kleinbem/kleinbem-site#89
resource "cloudflare_pages_project" "kleinbem_site" {
  account_id        = var.cloudflare_account_id
  name              = "kleinbem-site"
  production_branch = "main"

  # Holds the secrets CI puts with wrangler; v5 would overwrite them.
  lifecycle {
    ignore_changes = [deployment_configs]
  }
}

# The apex keeps its tunnel CNAME (main.tf); this redirect runs first.
resource "cloudflare_ruleset" "apex_to_www" {
  zone_id     = data.cloudflare_zone.main.id
  name        = "Apex to www redirect"
  description = "kleinbem.dev -> www.kleinbem.dev and http -> https for www"
  kind        = "zone"
  phase       = "http_request_dynamic_redirect"

  rules = [
    {
      ref         = "apex_to_www"
      description = "Redirect bare kleinbem.dev to www.kleinbem.dev, preserving path + query"
      expression  = "(http.host eq \"${local.primary_domain}\")"
      action      = "redirect"
      action_parameters = {
        from_value = {
          status_code           = 301
          preserve_query_string = true
          target_url = {
            expression = "concat(\"https://www.${local.primary_domain}\", http.request.uri.path)"
          }
        }
      }
    },
    {
      ref         = "www_http_to_https"
      description = "Redirect cleartext http://www.kleinbem.dev to https://www.kleinbem.dev, preserving path + query"
      expression  = "(http.host eq \"www.${local.primary_domain}\" and not ssl)"
      action      = "redirect"
      action_parameters = {
        from_value = {
          status_code           = 301
          preserve_query_string = true
          target_url = {
            expression = "concat(\"https://www.${local.primary_domain}\", http.request.uri.path)"
          }
        }
      }
    }
  ]
}
