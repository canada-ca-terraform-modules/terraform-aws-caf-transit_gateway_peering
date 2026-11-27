## Routing on the requester gateway. Peering attachments propagate no routes (net-TGW-Fabric.md, Cross-Environment
## Exceptions), so every route is static. The attachment ID comes from the accepter, so each resource waits until the
## peering is accepted and available.
resource "aws_ec2_transit_gateway_route_table" "requester" {
  transit_gateway_id = local.requester.transit_gateway_id
  region             = try(local.requester.region, null)

  tags = merge(var.tags, try(var.transit_gateway_peering.tags, {}), local.module_tag, { Name = local.route-table-names.requester })
}

resource "aws_ec2_transit_gateway_route_table_association" "requester" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment_accepter.this.transit_gateway_attachment_id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.requester.id
  region                         = try(local.requester.region, null)
}

# Traffic arriving over the peering is handed to the requester's own perimeter first.
resource "aws_ec2_transit_gateway_route" "requester_workload" {
  for_each = toset(try(local.requester.workload_cidrs, []))

  destination_cidr_block         = each.value
  transit_gateway_attachment_id  = local.requester.perimeter_attachment_id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.requester.id
  region                         = try(local.requester.region, null)
}

# The requester's perimeter sends the accepter's workload range over the peering.
resource "aws_ec2_transit_gateway_route" "requester_perimeter" {
  for_each = toset(try(local.accepter.workload_cidrs, []))

  destination_cidr_block         = each.value
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment_accepter.this.transit_gateway_attachment_id
  transit_gateway_route_table_id = local.requester.perimeter_route_table_id
  region                         = try(local.requester.region, null)
}
