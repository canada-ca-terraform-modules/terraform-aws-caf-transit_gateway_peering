output "object" {
  description = "Returns the full aws_ec2_transit_gateway_peering_attachment resource object"
  value       = aws_ec2_transit_gateway_peering_attachment.this
  sensitive   = true
}

output "id" {
  description = "Returns the ID of the peering attachment, which is the same on both gateways once the accepter has accepted it"
  value       = aws_ec2_transit_gateway_peering_attachment_accepter.this.transit_gateway_attachment_id
}

output "arn" {
  description = "Returns the ARN of the peering attachment"
  value       = aws_ec2_transit_gateway_peering_attachment.this.arn
}

output "name" {
  description = "Returns the name of the peering attachment"
  value       = local.peering-name
}

output "requester_route_table_id" {
  description = "Returns the ID of the peering route table of the requester gateway"
  value       = aws_ec2_transit_gateway_route_table.requester.id
}

output "accepter_route_table_id" {
  description = "Returns the ID of the peering route table of the accepter gateway"
  value       = aws_ec2_transit_gateway_route_table.accepter.id
}

output "routes" {
  description = "Returns the static routes created, keyed <side>|<table>|<destination CIDR> where side is requester or accepter and table is workload (the peering route table) or perimeter (the perimeter route table)"
  value = {
    for k, r in merge(
      { for c, x in aws_ec2_transit_gateway_route.requester_workload : "requester|workload|${c}" => x },
      { for c, x in aws_ec2_transit_gateway_route.requester_perimeter : "requester|perimeter|${c}" => x },
      { for c, x in aws_ec2_transit_gateway_route.accepter_workload : "accepter|workload|${c}" => x },
      { for c, x in aws_ec2_transit_gateway_route.accepter_perimeter : "accepter|perimeter|${c}" => x },
      ) : k => {
      route_table_id = r.transit_gateway_route_table_id
      attachment_id  = r.transit_gateway_attachment_id
    }
  }
}
