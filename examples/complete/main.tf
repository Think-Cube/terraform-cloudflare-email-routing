# Two zones of one account: the destination addresses are managed once, with the first zone,
# and the second zone forwards to them. A Worker handles invoices, and plus addressing is honoured.
module "main_zone" {
  # Outside this repository:
  # source = "git::https://github.com/Think-Cube/terraform-cloudflare-email-routing.git?ref=v1.0.0"
  source = "../.."

  zone_id            = var.main_zone_id
  account_id         = var.account_id
  support_subaddress = true

  destination_addresses = {
    support = { email = var.support_mailbox }
    billing = { email = var.billing_mailbox }
  }

  rules = {
    support = {
      name     = "Support"
      priority = 0
      matchers = [{ type = "literal", field = "to", value = "support@${var.main_zone_name}" }]
      actions  = [{ type = "forward", value = [var.support_mailbox] }]
    }
    invoices = {
      name     = "Invoices to the parser Worker"
      priority = 1
      matchers = [{ type = "literal", field = "to", value = "invoices@${var.main_zone_name}" }]
      actions  = [{ type = "worker", value = [var.invoice_worker_name] }]
    }
    billing = {
      name     = "Billing"
      priority = 2
      matchers = [{ type = "literal", field = "to", value = "billing@${var.main_zone_name}" }]
      actions  = [{ type = "forward", value = [var.billing_mailbox] }]
    }
    noreply = {
      name     = "Drop replies to noreply"
      priority = 3
      matchers = [{ type = "literal", field = "to", value = "noreply@${var.main_zone_name}" }]
      actions  = [{ type = "drop" }]
    }
  }

  catch_all = {
    name    = "Everything else to support"
    actions = [{ type = "forward", value = [var.support_mailbox] }]
  }
}

module "brand_zone" {
  # Outside this repository:
  # source = "git::https://github.com/Think-Cube/terraform-cloudflare-email-routing.git?ref=v1.0.0"
  source = "../.."

  zone_id = var.brand_zone_id

  rules = {
    support = {
      matchers = [{ type = "literal", field = "to", value = "support@${var.brand_zone_name}" }]
      actions  = [{ type = "forward", value = [var.support_mailbox] }]
    }
  }

  catch_all = {
    actions = [{ type = "drop" }]
  }

  # The addresses must exist before rules forward to them.
  depends_on = [module.main_zone]
}
