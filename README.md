# terraform-cloudflare-email-routing

[![CI](https://github.com/Think-Cube/terraform-cloudflare-email-routing/actions/workflows/module.yml/badge.svg)](https://github.com/Think-Cube/terraform-cloudflare-email-routing/actions/workflows/module.yml)
[![Release](https://img.shields.io/github/v/release/Think-Cube/terraform-cloudflare-email-routing)](https://github.com/Think-Cube/terraform-cloudflare-email-routing/releases)
[![License](https://img.shields.io/github/license/Think-Cube/terraform-cloudflare-email-routing)](LICENSE)

Terraform module for Cloudflare Email Routing on a zone: enabling it with its DNS records, plus addressing, destination addresses, routing rules that forward, drop or hand mail to a Worker, and the catch-all rule.

Email Routing is free on every plan. It receives mail for the domain and forwards it to existing mailboxes; it does not host mailboxes or send mail.

## Usage

```hcl
module "email_routing" {
  source = "git::https://github.com/Think-Cube/terraform-cloudflare-email-routing.git?ref=v1.0.0"

  zone_id    = "0123456789abcdef0123456789abcdef"
  account_id = "fedcba9876543210fedcba9876543210"

  destination_addresses = {
    owner = { email = "owner@example.net" }
  }

  rules = {
    contact = {
      matchers = [{ type = "literal", field = "to", value = "contact@example.com" }]
      actions  = [{ type = "forward", value = ["owner@example.net"] }]
    }
  }

  catch_all = {
    actions = [{ type = "drop" }]
  }
}
```

Pin `ref` to a release tag. Dependabot's `terraform` ecosystem proposes new releases of modules sourced this way.

The module does not configure the `cloudflare` provider; configure it in your root module, for example with an API token in `CLOUDFLARE_API_TOKEN`. The token needs `Email Routing Rules:Edit` and `Zone Settings:Edit` on the zone, and `Email Routing Addresses:Edit` on the account for destination addresses.

### Before the first apply

Enabling Email Routing adds MX records and an SPF record to the zone and locks them. Remove other MX records first, or the zone is `misconfigured`; the `status` output shows the result. Publish a DMARC record with the zone's DNS records, for example with [terraform-cloudflare-zone](https://github.com/Think-Cube/terraform-cloudflare-zone).

For a zone where Email Routing was enabled in the dashboard, set `dns = null` and manage only the rules.

### Destination addresses

Cloudflare sends every new destination address a verification email, and forwarding to it starts after the link in it is clicked. The `destination_addresses_verified` output shows which ones are verified.

Destination addresses belong to the account, not to the zone. When several zones forward to the same address, manage the address with one of them and leave `destination_addresses` empty in the others, as in the [complete](examples/complete) example.

### Rules

A rule matches the recipient address and has one action: `forward` to a destination address, `worker` to hand the message to a Worker with an `email` handler, or `drop`. `priority` orders the rules; rules without one run in the order Cloudflare assigns. Mail that no rule takes goes to the catch-all rule.

### Not covered

- Email Security, which is a separate Enterprise product with its own policies.
- Email Sending subdomains, which send mail and are configured with the sending service.
- `subdomain` of `cloudflare_email_routing_dns`, which Cloudflare has deprecated.

More in [examples](examples):

- [basic](examples/basic): contact addresses forwarded to one mailbox, everything else dropped.
- [complete](examples/complete): two zones sharing destination addresses, a Worker for invoices, priorities, plus addressing and a catch-all that forwards.

## Development

The module is tested with `terraform test` against a mocked `cloudflare` provider, so no Cloudflare account is needed:

```bash
terraform fmt -recursive
terraform init -backend=false
terraform test
terraform-docs .
```

Pull requests also run TFLint, a Trivy misconfiguration scan and the tests on the oldest and newest supported Terraform and provider versions.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.14 |
| cloudflare | >= 5.27.0, < 6.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| cloudflare | >= 5.27.0, < 6.0.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [cloudflare_email_routing_address.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/email_routing_address) | resource |
| [cloudflare_email_routing_catch_all.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/email_routing_catch_all) | resource |
| [cloudflare_email_routing_dns.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/email_routing_dns) | resource |
| [cloudflare_email_routing_rule.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/email_routing_rule) | resource |
| [cloudflare_email_routing_settings.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/email_routing_settings) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| zone_id | ID of the zone that receives the mail. | `string` | n/a | yes |
| account_id | ID of the account that owns the destination addresses; needed only with `destination_addresses`. | `string` | `null` | no |
| catch_all | What happens to mail that no rule takes; `null` leaves the catch-all rule as it is.<br/>- `actions`: `forward` with the destination address in `value`, `worker` with the Worker name in `value`, or `drop`.<br/>- `enabled`: whether the catch-all rule runs.<br/>- `name`, `source`, `owner_worker_tag` and `matchers`, which only accept `all`, as for `rules`. | <pre>object({<br/>    actions = list(object({<br/>      type  = string<br/>      value = optional(list(string))<br/>    }))<br/>    enabled          = optional(bool, true)<br/>    name             = optional(string)<br/>    source           = optional(string)<br/>    owner_worker_tag = optional(string)<br/>    matchers = optional(list(object({<br/>      type = string<br/>    })), [{ type = "all" }])<br/>  })</pre> | `null` | no |
| destination_addresses | Addresses that rules forward to, keyed by any name that stays stable. Cloudflare sends each one a verification email, and forwarding starts after the link in it is clicked.<br/>- `email`: the address.<br/>- `status`: `verified` or `unverified`; only account administrators can set `verified`.<br/>Destination addresses belong to the account and are shared by its zones, so manage each address in one configuration only. | <pre>map(object({<br/>    email  = string<br/>    status = optional(string)<br/>  }))</pre> | `{}` | no |
| dns | Enable Email Routing on the zone, which adds the MX and SPF records it needs and locks them. `name` is the domain to enable it for, the zone by default. `null` leaves Email Routing as it is, for zones where it is enabled outside Terraform. | <pre>object({<br/>    name = optional(string)<br/>  })</pre> | `{}` | no |
| rules | Routing rules, keyed by any name that stays stable:<br/>- `matchers`: which mail the rule takes, such as `{ type = "literal", field = "to", value = "info@example.com" }`.<br/>- `actions`: what happens to it: `forward` with the destination address in `value`, `worker` with the Worker name in `value`, or `drop`.<br/>- `name`: shown in the dashboard; the key by default.<br/>- `enabled`, `priority`: whether the rule runs, and its order among the zone's rules.<br/>- `source`, `owner_worker_tag`: `wrangler` with the Worker's tag for rules that a Worker's wrangler.jsonc owns; `api` by default. | <pre>map(object({<br/>    matchers = list(object({<br/>      type  = string<br/>      field = optional(string)<br/>      value = optional(string)<br/>    }))<br/>    actions = list(object({<br/>      type  = string<br/>      value = optional(list(string))<br/>    }))<br/>    name             = optional(string)<br/>    enabled          = optional(bool)<br/>    priority         = optional(number)<br/>    source           = optional(string)<br/>    owner_worker_tag = optional(string)<br/>  }))</pre> | `{}` | no |
| support_subaddress | Match plus addresses, such as `info+news@example.com`, against the rule for `info@example.com`. `null` leaves the setting as it is. | `bool` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| catch_all_id | ID of the catch-all rule, or `null` when the module does not manage it. |
| destination_address_ids | IDs of the destination addresses, by the keys of `destination_addresses`. |
| destination_addresses_verified | When each destination address was verified, by the keys of `destination_addresses`; `null` until the link in the verification email is clicked. |
| rule_ids | IDs of the routing rules, by the keys of `rules`. |
| status | State of Email Routing on the zone, such as `ready` or `misconfigured`, or `null` when the module does not enable it. |
<!-- END_TF_DOCS -->

## License

This project is licensed under the [MIT License](LICENSE).
