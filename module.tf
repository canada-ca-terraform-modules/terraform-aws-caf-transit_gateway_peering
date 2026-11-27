## The peering attachment, created on the requester gateway and accepted by accepter.tf; the routing is in
## requester_routing.tf and accepter_routing.tf. The rules on the two gateways are variable validations.
locals {
  requester = var.transit_gateway_peering.requester
  accepter  = var.transit_gateway_peering.accepter
}

data "aws_caller_identity" "accepter" {
  provider = aws.accepter
}

data "aws_region" "accepter" {
  provider = aws.accepter
}

resource "aws_ec2_transit_gateway_peering_attachment" "this" {
  transit_gateway_id      = local.requester.transit_gateway_id
  peer_transit_gateway_id = local.accepter.transit_gateway_id
  peer_account_id         = try(local.accepter.account_id, data.aws_caller_identity.accepter.account_id)
  peer_region             = try(local.accepter.region, data.aws_region.accepter.region)
  region                  = try(local.requester.region, null)

  dynamic "options" {
    for_each = try(var.transit_gateway_peering.dynamic_routing, null) != null ? [var.transit_gateway_peering.dynamic_routing] : []
    content {
      dynamic_routing = options.value
    }
  }

  # Tags - Merging tags provided by ESLZ with tags provided by the user. Name is last so the naming standard wins.
  tags = merge(var.tags, try(var.transit_gateway_peering.tags, {}), local.module_tag, { Name = local.peering-name })
}
