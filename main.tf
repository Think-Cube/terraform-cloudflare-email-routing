resource "cloudflare_email_routing_dns" "this" {
  count = var.dns != null ? 1 : 0

  zone_id = var.zone_id
  name    = var.dns.name
}

resource "cloudflare_email_routing_settings" "this" {
  count = var.support_subaddress != null ? 1 : 0

  zone_id            = var.zone_id
  support_subaddress = var.support_subaddress

  depends_on = [cloudflare_email_routing_dns.this]
}

resource "cloudflare_email_routing_address" "this" {
  for_each = var.destination_addresses

  account_id = var.account_id
  email      = each.value.email
  status     = each.value.status
}

resource "cloudflare_email_routing_rule" "this" {
  for_each = var.rules

  zone_id          = var.zone_id
  name             = coalesce(each.value.name, each.key)
  enabled          = each.value.enabled
  priority         = each.value.priority
  matchers         = each.value.matchers
  actions          = each.value.actions
  source           = each.value.source
  owner_worker_tag = each.value.owner_worker_tag

  # Rules need Email Routing enabled, and Cloudflare rejects forwarding to an address it does not know.
  depends_on = [cloudflare_email_routing_dns.this, cloudflare_email_routing_address.this]
}

resource "cloudflare_email_routing_catch_all" "this" {
  count = var.catch_all != null ? 1 : 0

  zone_id          = var.zone_id
  name             = var.catch_all.name
  enabled          = var.catch_all.enabled
  matchers         = var.catch_all.matchers
  actions          = var.catch_all.actions
  source           = var.catch_all.source
  owner_worker_tag = var.catch_all.owner_worker_tag

  depends_on = [cloudflare_email_routing_dns.this, cloudflare_email_routing_address.this]
}
