transit_gateway_peerings = {
  p3 = { # Key defines the userDefinedString; the peering is named "<env>-p3-tgwattach"
    # --- module.tf: the requester gateway (the default provider) ---
    requester = {
      transit_gateway_id       = "tgw-0123456789abcdef0"        # Required: the gateway that requests the peering
      profile                  = "P3"                           # Required: P3 or P6; both gateways must have the same profile
      environment              = "NonProd"                      # Required: Prod or NonProd; the two gateways must differ
      perimeter_attachment_id  = "tgw-attach-0123456789abcdef0" # Required: the perimeter VPC attachment of this gateway
      perimeter_route_table_id = "tgw-rtb-0123456789abcdef0"    # Required: the perimeter route table of this gateway
      workload_cidrs           = ["10.0.0.0/12"]                # Required: the narrowest supernets that carry the approved flows for this environment's workloads
      # route_table_name       = "my-requester-table"      # Optional: overrides "<env>-p3-requester-tgwrtb"
      # region                 = "ca-central-1"            # Optional: Default: the provider's region
    }

    # --- accepter.tf: the accepter gateway (the aws.accepter provider) ---
    accepter = {
      transit_gateway_id       = "tgw-0123456789abcdef1"        # Required
      profile                  = "P3"                           # Required
      environment              = "Prod"                         # Required
      perimeter_attachment_id  = "tgw-attach-0123456789abcdef1" # Required
      perimeter_route_table_id = "tgw-rtb-0123456789abcdef1"    # Required
      workload_cidrs           = ["10.16.0.0/12"]               # Required
      # route_table_name       = "my-accepter-table"       # Optional: overrides "<env>-p3-accepter-tgwrtb"
      # region                 = "ca-central-1"            # Optional: also the peer Region. Default: the Region of the aws.accepter provider
      # account_id             = "222222222222"            # Optional: the peer account. Default: the account of the aws.accepter provider
    }

    # --- module.tf: the remaining aws_ec2_transit_gateway_peering_attachment arguments ---
    # name            = "my-custom-name" # Optional: overrides the auto-derived "<env>-p3-tgwattach" name (max 256 characters)
    # dynamic_routing = "enable"         # Optional: enable or disable. Dynamic routing makes the peering propagate routes; the isolation design relies on static routes
    # tags = {                           # Optional: merged with ESLZ-level tags
    #   owner = "team-x"
    # }
  }
}
