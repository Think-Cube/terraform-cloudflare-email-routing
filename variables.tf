variable "zone_id" {
  description = "ID of the zone that receives the mail."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-f]{32}$", var.zone_id))
    error_message = "zone_id must be a 32-character Cloudflare zone ID."
  }
}

variable "account_id" {
  description = "ID of the account that owns the destination addresses; needed only with `destination_addresses`."
  type        = string
  default     = null

  validation {
    condition     = var.account_id == null || can(regex("^[0-9a-f]{32}$", var.account_id))
    error_message = "account_id must be a 32-character Cloudflare account ID."
  }
}

variable "dns" {
  description = "Enable Email Routing on the zone, which adds the MX and SPF records it needs and locks them. `name` is the domain to enable it for, the zone by default. `null` leaves Email Routing as it is, for zones where it is enabled outside Terraform."
  type = object({
    name = optional(string)
  })
  default = {}
}

variable "support_subaddress" {
  description = "Match plus addresses, such as `info+news@example.com`, against the rule for `info@example.com`. `null` leaves the setting as it is."
  type        = bool
  default     = null
}

variable "destination_addresses" {
  description = <<-EOT
    Addresses that rules forward to, keyed by any name that stays stable. Cloudflare sends each one a verification email, and forwarding starts after the link in it is clicked.
    - `email`: the address.
    - `status`: `verified` or `unverified`; only account administrators can set `verified`.
    Destination addresses belong to the account and are shared by its zones, so manage each address in one configuration only.
  EOT
  type = map(object({
    email  = string
    status = optional(string)
  }))
  default  = {}
  nullable = false

  validation {
    condition     = length(var.destination_addresses) == 0 || var.account_id != null
    error_message = "Set account_id to manage destination addresses."
  }

  validation {
    condition     = alltrue([for address in values(var.destination_addresses) : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", address.email))])
    error_message = "Every destination address must be an email address."
  }

  validation {
    condition     = alltrue([for address in values(var.destination_addresses) : address.status == null || contains(["verified", "unverified"], coalesce(address.status, "verified"))])
    error_message = "Destination address status must be verified or unverified."
  }

  validation {
    condition     = length(distinct([for address in values(var.destination_addresses) : lower(address.email)])) == length(var.destination_addresses)
    error_message = "Every destination address may appear only once."
  }
}

variable "rules" {
  description = <<-EOT
    Routing rules, keyed by any name that stays stable:
    - `matchers`: which mail the rule takes, such as `{ type = "literal", field = "to", value = "info@example.com" }`.
    - `actions`: what happens to it: `forward` with the destination address in `value`, `worker` with the Worker name in `value`, or `drop`.
    - `name`: shown in the dashboard; the key by default.
    - `enabled`, `priority`: whether the rule runs, and its order among the zone's rules.
    - `source`, `owner_worker_tag`: `wrangler` with the Worker's tag for rules that a Worker's wrangler.jsonc owns; `api` by default.
  EOT
  type = map(object({
    matchers = list(object({
      type  = string
      field = optional(string)
      value = optional(string)
    }))
    actions = list(object({
      type  = string
      value = optional(list(string))
    }))
    name             = optional(string)
    enabled          = optional(bool)
    priority         = optional(number)
    source           = optional(string)
    owner_worker_tag = optional(string)
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue(flatten([for rule in values(var.rules) : [
      for matcher in rule.matchers : matcher.type == "all" || (matcher.type == "literal" && matcher.field == "to" && try(trimspace(matcher.value) != "", false))
    ]]))
    error_message = "Every matcher must be { type = \"all\" } or { type = \"literal\", field = \"to\", value = \"<address>\" }."
  }

  validation {
    condition     = alltrue([for rule in values(var.rules) : length(rule.matchers) > 0 && length(rule.actions) > 0])
    error_message = "Every rule needs at least one matcher and one action."
  }

  validation {
    condition = alltrue(flatten([for rule in values(var.rules) : [
      for action in rule.actions : action.type == "drop" ? length(coalesce(action.value, [])) == 0 : contains(["forward", "worker"], action.type) && length(coalesce(action.value, [])) == 1
    ]]))
    error_message = "Every action must be forward or worker with one value, the address or the Worker name, or drop without a value."
  }

  validation {
    condition     = alltrue([for rule in values(var.rules) : rule.source == null || (contains(["api", "wrangler"], coalesce(rule.source, "api")) && (coalesce(rule.source, "api") != "wrangler" || rule.owner_worker_tag != null))])
    error_message = "Rule source must be api or wrangler, and wrangler needs owner_worker_tag."
  }
}

variable "catch_all" {
  description = <<-EOT
    What happens to mail that no rule takes; `null` leaves the catch-all rule as it is.
    - `actions`: `forward` with the destination address in `value`, `worker` with the Worker name in `value`, or `drop`.
    - `enabled`: whether the catch-all rule runs.
    - `name`, `source`, `owner_worker_tag` and `matchers`, which only accept `all`, as for `rules`.
  EOT
  type = object({
    actions = list(object({
      type  = string
      value = optional(list(string))
    }))
    enabled          = optional(bool, true)
    name             = optional(string)
    source           = optional(string)
    owner_worker_tag = optional(string)
    matchers = optional(list(object({
      type = string
    })), [{ type = "all" }])
  })
  default = null

  validation {
    condition = var.catch_all == null || try(length(var.catch_all.actions) > 0 && alltrue([
      for action in var.catch_all.actions : action.type == "drop" ? length(coalesce(action.value, [])) == 0 : contains(["forward", "worker"], action.type) && length(coalesce(action.value, [])) == 1
    ]), false)
    error_message = "The catch-all needs an action: forward or worker with one value, or drop without a value."
  }

  validation {
    condition     = var.catch_all == null || try(alltrue([for matcher in var.catch_all.matchers : matcher.type == "all"]), false)
    error_message = "Catch-all matchers only accept type all."
  }

  validation {
    condition     = var.catch_all == null || try(var.catch_all.source == null || (contains(["api", "wrangler"], var.catch_all.source) && (var.catch_all.source != "wrangler" || var.catch_all.owner_worker_tag != null)), false)
    error_message = "Catch-all source must be api or wrangler, and wrangler needs owner_worker_tag."
  }
}
