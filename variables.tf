variable "tags" {
  description = "Tags applied to all resources (merged with transit_gateway_peering.tags)"
  type        = map(string)
  default     = {}
}

variable "env" {
  description = "(Required) env value used in name generation"
  type        = string
}

variable "userDefinedString" {
  description = "(Required) UserDefinedString part of the name of the transit gateway peering"
  type        = string
}

variable "transit_gateway_peering" {
  description = "(Required) Object describing the peering between a requester and an accepter transit gateway and the routing on both sides (see TFVars Parameters in the README). Optional `name` key overrides the auto-derived \"<env>-<userDefinedString>-tgwattach\" name."
  type        = any
  validation {
    condition = alltrue([
      for s in [try(var.transit_gateway_peering.requester, null), try(var.transit_gateway_peering.accepter, null)] :
      s != null && try(s.transit_gateway_id, null) != null && try(s.perimeter_attachment_id, null) != null && try(s.perimeter_route_table_id, null) != null && length(try(s.workload_cidrs, [])) > 0
    ])
    error_message = "transit_gateway_peering.requester and .accepter each need a transit_gateway_id, a perimeter_attachment_id, a perimeter_route_table_id and at least one workload_cidrs (net-TGW-Fabric.md, Cross-Environment Exceptions)."
  }

  validation {
    condition     = try(var.transit_gateway_peering.requester.profile, null) != null && try(var.transit_gateway_peering.requester.profile, null) == try(var.transit_gateway_peering.accepter.profile, null)
    error_message = "A peering joins two gateways of the same profile, never P3 with P6 (net-TGW-Fabric.md, Isolation Rules): requester.profile and accepter.profile must be set and equal."
  }

  validation {
    condition     = try(var.transit_gateway_peering.requester.environment, null) != null && try(var.transit_gateway_peering.accepter.environment, null) != null && try(var.transit_gateway_peering.requester.environment, null) != try(var.transit_gateway_peering.accepter.environment, null)
    error_message = "A peering joins the gateways of two different environments (net-TGW-Fabric.md, Cross-Environment Exceptions): requester.environment and accepter.environment must be set and differ."
  }
}
