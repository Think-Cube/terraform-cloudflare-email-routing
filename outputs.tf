output "status" {
  description = "State of Email Routing on the zone, such as `ready` or `misconfigured`, or `null` when the module does not enable it."
  value       = one(cloudflare_email_routing_dns.this[*].status)
}

output "destination_address_ids" {
  description = "IDs of the destination addresses, by the keys of `destination_addresses`."
  value       = { for key, address in cloudflare_email_routing_address.this : key => address.id }
}

output "destination_addresses_verified" {
  description = "When each destination address was verified, by the keys of `destination_addresses`; `null` until the link in the verification email is clicked."
  value       = { for key, address in cloudflare_email_routing_address.this : key => address.verified }
}

output "rule_ids" {
  description = "IDs of the routing rules, by the keys of `rules`."
  value       = { for key, rule in cloudflare_email_routing_rule.this : key => rule.id }
}

output "catch_all_id" {
  description = "ID of the catch-all rule, or `null` when the module does not manage it."
  value       = one(cloudflare_email_routing_catch_all.this[*].id)
}
