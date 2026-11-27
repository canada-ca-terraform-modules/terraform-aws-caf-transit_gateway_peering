# terraform-aws-caf-transit_gateway_peering

CAF-compliant Terraform module for peering two **existing** transit gateways of the same profile that serve two different environments, and for the routing that keeps every approved flow inspected by both perimeters. One module instance creates one peering: the `aws_ec2_transit_gateway_peering_attachment` and its `aws_ec2_transit_gateway_peering_attachment_accepter`, plus on each gateway a peering route table, its association with the peering attachment and the static routes (aws provider `~> 6.0`, tested against `6.69.1`).

See [Scope](#scope) below for the resources that are deliberately **not** part of this module.

## Usage

### ESLZ module block (`ESLZ/transit_gateway_peering.tf`)

```hcl
module "transit_gateway_peering" {
  source   = "github.com/canada-ca-terraform-modules/terraform-aws-caf-transit_gateway_peering.git?ref=v1.0.0"
  for_each = var.transit_gateway_peerings

  providers = {
    aws          = aws
    aws.accepter = aws.accepter
  }

  userDefinedString       = each.key
  env                     = var.env
  transit_gateway_peering = each.value
  tags                    = var.tags
}
```

Config is always a map keyed by name, so one stack can carry any number of peerings. See [`ESLZ/transit_gateway_peering.tfvars`](ESLZ/transit_gateway_peering.tfvars) for the full set of `transit_gateway_peering` object parameters.

The module takes two providers: the default `aws` creates everything on the requester gateway and `aws.accepter` accepts the peering and creates everything on the accepter gateway, in the accepter's account and Region. The gateways, their perimeter attachments and perimeter route tables are IDs created elsewhere (the shared network and perimeter blueprints), so this module takes them literally; no lookup maps are needed.

The routing follows `net-TGW-Fabric.md`, Cross-Environment Exceptions. Peering attachments propagate no routes, so every route is static:

- On each gateway the peering attachment is associated with a peering route table whose only routes send that gateway's own `workload_cidrs` to its own perimeter attachment, so traffic arriving over the peering reaches the local perimeter first.
- On each gateway the perimeter route table gets a static route for the other environment's `workload_cidrs` to the peering attachment.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.68 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.69.1 |
| <a name="provider_aws.accepter"></a> [aws.accepter](#provider\_aws.accepter) | 6.69.1 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_ec2_transit_gateway_peering_attachment.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_peering_attachment) | resource |
| [aws_ec2_transit_gateway_peering_attachment_accepter.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_peering_attachment_accepter) | resource |
| [aws_ec2_transit_gateway_route.accepter_perimeter](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_route) | resource |
| [aws_ec2_transit_gateway_route.accepter_workload](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_route) | resource |
| [aws_ec2_transit_gateway_route.requester_perimeter](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_route) | resource |
| [aws_ec2_transit_gateway_route.requester_workload](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_route) | resource |
| [aws_ec2_transit_gateway_route_table.accepter](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_route_table) | resource |
| [aws_ec2_transit_gateway_route_table.requester](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_route_table) | resource |
| [aws_ec2_transit_gateway_route_table_association.accepter](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_route_table_association) | resource |
| [aws_ec2_transit_gateway_route_table_association.requester](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_route_table_association) | resource |
| [aws_caller_identity.accepter](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_region.accepter](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_env"></a> [env](#input\_env) | (Required) env value used in name generation | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to all resources (merged with transit\_gateway\_peering.tags) | `map(string)` | `{}` | no |
| <a name="input_transit_gateway_peering"></a> [transit\_gateway\_peering](#input\_transit\_gateway\_peering) | (Required) Object describing the peering between a requester and an accepter transit gateway and the routing on both sides (see TFVars Parameters in the README). Optional `name` key overrides the auto-derived "<env>-<userDefinedString>-tgwattach" name. | `any` | n/a | yes |
| <a name="input_userDefinedString"></a> [userDefinedString](#input\_userDefinedString) | (Required) UserDefinedString part of the name of the transit gateway peering | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_accepter_route_table_id"></a> [accepter\_route\_table\_id](#output\_accepter\_route\_table\_id) | Returns the ID of the peering route table of the accepter gateway |
| <a name="output_arn"></a> [arn](#output\_arn) | Returns the ARN of the peering attachment |
| <a name="output_id"></a> [id](#output\_id) | Returns the ID of the peering attachment, which is the same on both gateways once the accepter has accepted it |
| <a name="output_name"></a> [name](#output\_name) | Returns the name of the peering attachment |
| <a name="output_object"></a> [object](#output\_object) | Returns the full aws\_ec2\_transit\_gateway\_peering\_attachment resource object |
| <a name="output_requester_route_table_id"></a> [requester\_route\_table\_id](#output\_requester\_route\_table\_id) | Returns the ID of the peering route table of the requester gateway |
| <a name="output_routes"></a> [routes](#output\_routes) | Returns the static routes created, keyed <side>\|<table>\|<destination CIDR> where side is requester or accepter and table is workload (the peering route table) or perimeter (the perimeter route table) |
<!-- END_TF_DOCS -->

## TFVars Parameters

Every key of the `transit_gateway_peering` object. `requester` and `accepter` take the same keys.

| Parameter | Type | Default | Description |
| --------- | ---- | ------- | ----------- |
| `name` | string | `null` | Optional custom name, used as the whole name of the peering (the `Name` tag) and as the base of the route table names. When omitted, defaults to `"<env>-<userDefinedString>-tgwattach"`. Either way lowercased, stripped to `[0-9a-z-]` and truncated to 256 characters (the limit of a tag value). |
| `requester` / `accepter` | object | required | The two sides, described below. |
| `dynamic_routing` | string | `null` | `enable` or `disable`, the `options` block of the peering attachment. Dynamic routing makes the peering propagate routes; the isolation design relies on static routes. |
| `tags` | map(string) | `{}` | Merged with ESLZ-level tags; the `Name` tag always follows the naming standard. |

Keys of `requester` and `accepter`:

| Parameter | Type | Default | Description |
| --------- | ---- | ------- | ----------- |
| `transit_gateway_id` | string | required | The gateway of this side. |
| `profile` | string | required | `P3` or `P6`. The two sides must have the same profile: a P3 gateway is never joined to a P6 gateway. |
| `environment` | string | required | `Prod` or `NonProd`. The two sides must differ. |
| `perimeter_attachment_id` | string | required | The perimeter VPC attachment of this gateway. |
| `perimeter_route_table_id` | string | required | The perimeter route table of this gateway, which gets the static route for the other side's range. |
| `workload_cidrs` | list(string) | required | The narrowest supernets that carry the approved flows for this environment's workloads (at least one). |
| `route_table_name` | string | `null` | Overrides the name of the peering route table of this side, `"<base>-<side>-tgwrtb"` by default. |
| `region` | string | provider region | Region of the gateway; on `accepter` also the peer Region of the peering. |
| `account_id` | string | provider account | `accepter` only: the account of the peer gateway. Defaults to the account of the `aws.accepter` provider. |

## Scope

The module covers `aws_ec2_transit_gateway_peering_attachment` and `aws_ec2_transit_gateway_peering_attachment_accepter`, and, because the Task that asks for the peering requires them (net-TGW-Fabric.md, Cross-Environment Exceptions), the `aws_ec2_transit_gateway_route_table`, `aws_ec2_transit_gateway_route_table_association` and `aws_ec2_transit_gateway_route` of the peering route tables and perimeter routes. The other `aws_ec2_transit_gateway*` resources are deliberately **out of scope**; they belong to `terraform-aws-caf-transit_gateway`, which creates the gateway itself and cannot manage a peering on a gateway it does not own:

- `aws_ec2_transit_gateway` and its VPC, Connect and multicast resources
- the workload, perimeter and endpoint route tables of a gateway

`scripts/coverage_check.sh hashicorp/aws 6.69.1 aws_ec2_transit_gateway_peering .` reports full parity for the two peering resources.
