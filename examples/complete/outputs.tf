output "status" {
  description = "State of Email Routing on each zone."
  value = {
    main  = module.main_zone.status
    brand = module.brand_zone.status
  }
}

output "destination_addresses_verified" {
  description = "When each mailbox was verified; null until the link in the verification email is clicked."
  value       = module.main_zone.destination_addresses_verified
}
