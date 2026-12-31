output "status" {
  description = "State of Email Routing on the zone."
  value       = module.email_routing.status
}

output "destination_addresses_verified" {
  description = "When the mailbox was verified; null until the link in the verification email is clicked."
  value       = module.email_routing.destination_addresses_verified
}
