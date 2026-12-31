mock_provider "cloudflare" {}

variables {
  zone_id = "0123456789abcdef0123456789abcdef"
}

run "defaults" {
  command = apply

  assert {
    condition     = length(cloudflare_email_routing_dns.this) == 1 && cloudflare_email_routing_dns.this[0].zone_id == var.zone_id
    error_message = "Email Routing must be enabled on the zone by default."
  }

  assert {
    condition = (
      length(cloudflare_email_routing_settings.this) == 0 && length(cloudflare_email_routing_address.this) == 0 &&
      length(cloudflare_email_routing_rule.this) == 0 && length(cloudflare_email_routing_catch_all.this) == 0
    )
    error_message = "Nothing else may be managed by default."
  }
}

run "complete" {
  command = apply

  variables {
    account_id         = "fedcba9876543210fedcba9876543210"
    support_subaddress = true
    destination_addresses = {
      owner = { email = "owner@example.net" }
    }
    rules = {
      info = {
        matchers = [{ type = "literal", field = "to", value = "info@example.com" }]
        actions  = [{ type = "forward", value = ["owner@example.net"] }]
      }
      parser = {
        name     = "Invoices to the parser Worker"
        priority = 10
        matchers = [{ type = "literal", field = "to", value = "invoices@example.com" }]
        actions  = [{ type = "worker", value = ["invoice-parser"] }]
      }
      noreply = {
        enabled  = false
        matchers = [{ type = "literal", field = "to", value = "noreply@example.com" }]
        actions  = [{ type = "drop" }]
      }
    }
    catch_all = {
      actions = [{ type = "drop" }]
    }
  }

  assert {
    condition     = cloudflare_email_routing_settings.this[0].support_subaddress == true
    error_message = "Subaddressing must be managed when set."
  }

  assert {
    condition     = cloudflare_email_routing_address.this["owner"].account_id == var.account_id && cloudflare_email_routing_address.this["owner"].email == "owner@example.net"
    error_message = "Destination addresses must belong to the account."
  }

  assert {
    condition     = cloudflare_email_routing_rule.this["info"].name == "info" && cloudflare_email_routing_rule.this["parser"].name == "Invoices to the parser Worker"
    error_message = "Rule names must default to the key."
  }

  assert {
    condition     = cloudflare_email_routing_rule.this["parser"].actions[0].type == "worker" && cloudflare_email_routing_rule.this["parser"].priority == 10
    error_message = "Rule actions and priority must be passed through."
  }

  assert {
    condition     = cloudflare_email_routing_rule.this["noreply"].enabled == false
    error_message = "Disabled rules must stay disabled."
  }

  assert {
    condition = (
      cloudflare_email_routing_catch_all.this[0].enabled == true &&
      cloudflare_email_routing_catch_all.this[0].matchers[0].type == "all" &&
      cloudflare_email_routing_catch_all.this[0].actions[0].type == "drop"
    )
    error_message = "The catch-all must match all mail and be enabled by default."
  }

  assert {
    condition     = length(output.rule_ids) == 3 && output.catch_all_id != null && output.destination_address_ids["owner"] != null
    error_message = "Outputs must expose the rules, the catch-all and the addresses."
  }
}

run "enabled_outside_terraform" {
  command = plan

  variables {
    dns = null
    rules = {
      info = {
        matchers = [{ type = "literal", field = "to", value = "info@example.com" }]
        actions  = [{ type = "forward", value = ["owner@example.net"] }]
      }
    }
  }

  assert {
    condition     = length(cloudflare_email_routing_dns.this) == 0 && length(cloudflare_email_routing_rule.this) == 1
    error_message = "With dns = null, rules must be managed without enabling Email Routing."
  }
}

run "addresses_without_account" {
  command = plan

  variables {
    destination_addresses = {
      owner = { email = "owner@example.net" }
    }
  }

  expect_failures = [var.destination_addresses]
}

run "invalid_address" {
  command = plan

  variables {
    account_id = "fedcba9876543210fedcba9876543210"
    destination_addresses = {
      owner = { email = "owner" }
    }
  }

  expect_failures = [var.destination_addresses]
}

run "invalid_matcher" {
  command = plan

  variables {
    rules = {
      bad = {
        matchers = [{ type = "literal", value = "info@example.com" }]
        actions  = [{ type = "drop" }]
      }
    }
  }

  expect_failures = [var.rules]
}

run "forward_without_address" {
  command = plan

  variables {
    rules = {
      bad = {
        matchers = [{ type = "literal", field = "to", value = "info@example.com" }]
        actions  = [{ type = "forward" }]
      }
    }
  }

  expect_failures = [var.rules]
}

run "invalid_action" {
  command = plan

  variables {
    rules = {
      bad = {
        matchers = [{ type = "all" }]
        actions  = [{ type = "bounce" }]
      }
    }
  }

  expect_failures = [var.rules]
}

run "wrangler_without_tag" {
  command = plan

  variables {
    rules = {
      bad = {
        matchers = [{ type = "all" }]
        actions  = [{ type = "drop" }]
        source   = "wrangler"
      }
    }
  }

  expect_failures = [var.rules]
}

run "catch_all_literal_matcher" {
  command = plan

  variables {
    catch_all = {
      actions  = [{ type = "drop" }]
      matchers = [{ type = "literal" }]
    }
  }

  expect_failures = [var.catch_all]
}

run "catch_all_without_action" {
  command = plan

  variables {
    catch_all = {
      actions = []
    }
  }

  expect_failures = [var.catch_all]
}
