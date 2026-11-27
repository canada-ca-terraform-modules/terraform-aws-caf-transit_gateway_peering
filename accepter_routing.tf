## Routing on the accepter gateway, the mirror of requester_routing.tf, created in the accepter's account and Region.
resource "aws_ec2_transit_gateway_route_table" "accepter" {
  provider = aws.accepter

  transit_gateway_id = local.accepter.transit_gateway_id
  region             = try(local.accepter.region, null)

  tags = merge(var.tags, try(var.transit_gateway_peering.tags, {}), local.module_tag, { Name = local.route-table-names.accepter })
}

resource "aws_ec2_transit_gateway_route_table_association" "accepter" {
  provider = aws.accepter

  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment_accepter.this.transit_gateway_attachment_id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.accepter.id
  region                         = try(local.accepter.region, null)
}

# Traffic arriving over the peering is handed to the accepter's own perimeter first.
resource "aws_ec2_transit_gateway_route" "accepter_workload" {
  provider = aws.accepter
  for_each = toset(try(local.accepter.workload_cidrs, []))

  destination_cidr_block         = each.value
  transit_gateway_attachment_id  = local.accepter.perimeter_attachment_id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.accepter.id
  region                         = try(local.accepter.region, null)
}

# The accepter's perimeter sends the requester's workload range over the peering.
resource "aws_ec2_transit_gateway_route" "accepter_perimeter" {
  provider = aws.accepter
  for_each = toset(try(local.requester.workload_cidrs, []))

  destination_cidr_block         = each.value
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment_accepter.this.transit_gateway_attachment_id
  transit_gateway_route_table_id = local.accepter.perimeter_route_table_id
  region                         = try(local.accepter.region, null)
}
