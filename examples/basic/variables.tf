variable "account_id" {
  description = "ID of the Cloudflare account."
  type        = string
}

variable "zone_id" {
  description = "ID of the zone that receives the mail."
  type        = string
}

variable "zone_name" {
  description = "Domain name of the zone, such as example.com."
  type        = string
}

variable "mailbox" {
  description = "Mailbox that receives the forwarded mail, at another provider."
  type        = string
}
