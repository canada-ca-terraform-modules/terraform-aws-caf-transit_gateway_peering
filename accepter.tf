## The accepter side: the peering attachment is accepted in the accepter gateway's account and Region.
resource "aws_ec2_transit_gateway_peering_attachment_accepter" "this" {
  provider = aws.accepter

  transit_gateway_attachment_id = aws_ec2_transit_gateway_peering_attachment.this.id
  region                        = try(local.accepter.region, null)

  # Tags - Merging tags provided by ESLZ with tags provided by the user. Name is last so the naming standard wins.
  tags = merge(var.tags, try(var.transit_gateway_peering.tags, {}), local.module_tag, { Name = local.peering-name })
}
