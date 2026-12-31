# Mail to the domain's contact addresses forwarded to one mailbox, and everything else dropped.
module "email_routing" {
  # Outside this repository:
  # source = "git::https://github.com/Think-Cube/terraform-cloudflare-email-routing.git?ref=v1.0.0"
  source = "../.."

  zone_id    = var.zone_id
  account_id = var.account_id

  destination_addresses = {
    owner = { email = var.mailbox }
  }

  rules = {
    for name in ["contact", "info", "abuse", "postmaster"] : name => {
      matchers = [{ type = "literal", field = "to", value = "${name}@${var.zone_name}" }]
      actions  = [{ type = "forward", value = [var.mailbox] }]
    }
  }

  catch_all = {
    actions = [{ type = "drop" }]
  }
}
