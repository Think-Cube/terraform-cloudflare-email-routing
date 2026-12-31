variable "account_id" {
  description = "ID of the Cloudflare account."
  type        = string
}

variable "main_zone_id" {
  description = "ID of the main zone."
  type        = string
}

variable "main_zone_name" {
  description = "Domain name of the main zone, such as example.com."
  type        = string
}

variable "brand_zone_id" {
  description = "ID of the second zone."
  type        = string
}

variable "brand_zone_name" {
  description = "Domain name of the second zone, such as example.net."
  type        = string
}

variable "support_mailbox" {
  description = "Mailbox of the support team."
  type        = string
}

variable "billing_mailbox" {
  description = "Mailbox of the billing team."
  type        = string
}

variable "invoice_worker_name" {
  description = "Name of the Worker that parses invoices, with an email handler."
  type        = string
}
