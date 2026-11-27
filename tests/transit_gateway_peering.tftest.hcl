# One run per feature, proving both presence (when configured) and absence (when not).

mock_provider "aws" {}

mock_provider "aws" {
  alias = "accepter"

  mock_data "aws_caller_identity" {
    defaults = { account_id = "222222222222" }
  }

  mock_data "aws_region" {
    defaults = { region = "ca-central-1" }
  }
}

variables {
  env               = "G3Dg"
  userDefinedString = "p3"
  tags              = { environment = "test" }
  transit_gateway_peering = {
    requester = {
      transit_gateway_id       = "tgw-0000000000000001"
      profile                  = "P3"
      environment              = "NonProd"
      perimeter_attachment_id  = "tgw-attach-0000000000000001"
      perimeter_route_table_id = "tgw-rtb-0000000000000001"
      workload_cidrs           = ["10.0.0.0/12"]
    }
    accepter = {
      transit_gateway_id       = "tgw-0000000000000011"
      profile                  = "P3"
      environment              = "Prod"
      perimeter_attachment_id  = "tgw-attach-0000000000000011"
      perimeter_route_table_id = "tgw-rtb-0000000000000011"
      workload_cidrs           = ["10.16.0.0/12", "10.32.0.0/16"]
    }
  }
}

# ---------------------------------------------------------------------------
# peering
# ---------------------------------------------------------------------------
run "peers_the_requester_gateway_with_the_accepter_gateway" {
  command = apply

  assert {
    condition     = aws_ec2_transit_gateway_peering_attachment.this.transit_gateway_id == "tgw-0000000000000001" && aws_ec2_transit_gateway_peering_attachment.this.peer_transit_gateway_id == "tgw-0000000000000011"
    error_message = "The peering must join the requester gateway to the accepter gateway"
  }
  assert {
    condition     = aws_ec2_transit_gateway_peering_attachment.this.peer_account_id == "222222222222" && aws_ec2_transit_gateway_peering_attachment.this.peer_region == "ca-central-1"
    error_message = "The accepter account and Region must default to those of the aws.accepter provider"
  }
  assert {
    condition     = aws_ec2_transit_gateway_peering_attachment_accepter.this.transit_gateway_attachment_id == aws_ec2_transit_gateway_peering_attachment.this.id
    error_message = "The accepter must accept the attachment the requester created"
  }
  assert {
    condition     = length(aws_ec2_transit_gateway_peering_attachment.this.options) == 0
    error_message = "options must be absent unless dynamic_routing is set"
  }
}

run "literal_accepter_account_and_region_are_passed_through" {
  command = plan

  variables {
    transit_gateway_peering = {
      requester = {
        transit_gateway_id       = "tgw-0000000000000001"
        profile                  = "P3"
        environment              = "NonProd"
        perimeter_attachment_id  = "tgw-attach-0000000000000001"
        perimeter_route_table_id = "tgw-rtb-0000000000000001"
        workload_cidrs           = ["10.0.0.0/12"]
      }
      accepter = {
        transit_gateway_id       = "tgw-0000000000000011"
        profile                  = "P3"
        environment              = "Prod"
        perimeter_attachment_id  = "tgw-attach-0000000000000011"
        perimeter_route_table_id = "tgw-rtb-0000000000000011"
        workload_cidrs           = ["10.16.0.0/12"]
        account_id               = "333333333333"
        region                   = "ca-west-1"
      }
    }
  }

  assert {
    condition     = aws_ec2_transit_gateway_peering_attachment.this.peer_account_id == "333333333333" && aws_ec2_transit_gateway_peering_attachment.this.peer_region == "ca-west-1"
    error_message = "accepter.account_id and accepter.region must override the provider's"
  }
  assert {
    condition     = aws_ec2_transit_gateway_peering_attachment_accepter.this.region == "ca-west-1" && aws_ec2_transit_gateway_route_table.accepter.region == "ca-west-1"
    error_message = "accepter.region must reach every resource created on the accepter gateway"
  }
}

run "requester_region_reaches_every_resource_on_the_requester_gateway" {
  command = plan

  variables {
    transit_gateway_peering = {
      requester = {
        transit_gateway_id       = "tgw-0000000000000001"
        profile                  = "P3"
        environment              = "NonProd"
        perimeter_attachment_id  = "tgw-attach-0000000000000001"
        perimeter_route_table_id = "tgw-rtb-0000000000000001"
        workload_cidrs           = ["10.0.0.0/12"]
        region                   = "ca-west-1"
      }
      accepter = {
        transit_gateway_id       = "tgw-0000000000000011"
        profile                  = "P3"
        environment              = "Prod"
        perimeter_attachment_id  = "tgw-attach-0000000000000011"
        perimeter_route_table_id = "tgw-rtb-0000000000000011"
        workload_cidrs           = ["10.16.0.0/12"]
      }
    }
  }

  assert {
    condition     = aws_ec2_transit_gateway_peering_attachment.this.region == "ca-west-1" && aws_ec2_transit_gateway_route_table.requester.region == "ca-west-1" && aws_ec2_transit_gateway_route_table_association.requester.region == "ca-west-1"
    error_message = "requester.region must reach every resource created on the requester gateway"
  }
}

run "dynamic_routing_is_passed_to_the_peering_options" {
  command = plan

  variables {
    transit_gateway_peering = {
      dynamic_routing = "enable"
      requester = {
        transit_gateway_id       = "tgw-0000000000000001"
        profile                  = "P3"
        environment              = "NonProd"
        perimeter_attachment_id  = "tgw-attach-0000000000000001"
        perimeter_route_table_id = "tgw-rtb-0000000000000001"
        workload_cidrs           = ["10.0.0.0/12"]
      }
      accepter = {
        transit_gateway_id       = "tgw-0000000000000011"
        profile                  = "P3"
        environment              = "Prod"
        perimeter_attachment_id  = "tgw-attach-0000000000000011"
        perimeter_route_table_id = "tgw-rtb-0000000000000011"
        workload_cidrs           = ["10.16.0.0/12"]
      }
    }
  }

  assert {
    condition     = aws_ec2_transit_gateway_peering_attachment.this.options[0].dynamic_routing == "enable"
    error_message = "dynamic_routing must reach the peering options"
  }
}

# ---------------------------------------------------------------------------
# isolation rules
# ---------------------------------------------------------------------------
run "a_p3_gateway_cannot_be_paired_with_a_p6_gateway" {
  command = plan

  variables {
    transit_gateway_peering = {
      requester = {
        transit_gateway_id       = "tgw-0000000000000001"
        profile                  = "P3"
        environment              = "NonProd"
        perimeter_attachment_id  = "tgw-attach-0000000000000001"
        perimeter_route_table_id = "tgw-rtb-0000000000000001"
        workload_cidrs           = ["10.0.0.0/12"]
      }
      accepter = {
        transit_gateway_id       = "tgw-0000000000000012"
        profile                  = "P6"
        environment              = "Prod"
        perimeter_attachment_id  = "tgw-attach-0000000000000012"
        perimeter_route_table_id = "tgw-rtb-0000000000000012"
        workload_cidrs           = ["10.16.0.0/12"]
      }
    }
  }

  expect_failures = [var.transit_gateway_peering]
}

run "a_gateway_without_a_profile_is_rejected" {
  command = plan

  variables {
    transit_gateway_peering = {
      requester = {
        transit_gateway_id       = "tgw-0000000000000001"
        environment              = "NonProd"
        perimeter_attachment_id  = "tgw-attach-0000000000000001"
        perimeter_route_table_id = "tgw-rtb-0000000000000001"
        workload_cidrs           = ["10.0.0.0/12"]
      }
      accepter = {
        transit_gateway_id       = "tgw-0000000000000011"
        environment              = "Prod"
        perimeter_attachment_id  = "tgw-attach-0000000000000011"
        perimeter_route_table_id = "tgw-rtb-0000000000000011"
        workload_cidrs           = ["10.16.0.0/12"]
      }
    }
  }

  expect_failures = [var.transit_gateway_peering]
}

run "two_gateways_of_the_same_environment_are_rejected" {
  command = plan

  variables {
    transit_gateway_peering = {
      requester = {
        transit_gateway_id       = "tgw-0000000000000001"
        profile                  = "P3"
        environment              = "NonProd"
        perimeter_attachment_id  = "tgw-attach-0000000000000001"
        perimeter_route_table_id = "tgw-rtb-0000000000000001"
        workload_cidrs           = ["10.0.0.0/12"]
      }
      accepter = {
        transit_gateway_id       = "tgw-0000000000000011"
        profile                  = "P3"
        environment              = "NonProd"
        perimeter_attachment_id  = "tgw-attach-0000000000000011"
        perimeter_route_table_id = "tgw-rtb-0000000000000011"
        workload_cidrs           = ["10.16.0.0/12"]
      }
    }
  }

  expect_failures = [var.transit_gateway_peering]
}

run "a_missing_gateway_id_is_rejected" {
  command = plan

  variables {
    transit_gateway_peering = {
      requester = {
        profile                  = "P3"
        environment              = "NonProd"
        perimeter_attachment_id  = "tgw-attach-0000000000000001"
        perimeter_route_table_id = "tgw-rtb-0000000000000001"
        workload_cidrs           = ["10.0.0.0/12"]
      }
      accepter = {
        transit_gateway_id       = "tgw-0000000000000011"
        profile                  = "P3"
        environment              = "Prod"
        perimeter_attachment_id  = "tgw-attach-0000000000000011"
        perimeter_route_table_id = "tgw-rtb-0000000000000011"
        workload_cidrs           = ["10.16.0.0/12"]
      }
    }
  }

  expect_failures = [var.transit_gateway_peering]
}

run "a_side_without_a_perimeter_attachment_or_workload_range_is_rejected" {
  command = plan

  variables {
    transit_gateway_peering = {
      requester = {
        transit_gateway_id       = "tgw-0000000000000001"
        profile                  = "P3"
        environment              = "NonProd"
        perimeter_route_table_id = "tgw-rtb-0000000000000001"
        workload_cidrs           = []
      }
      accepter = {
        transit_gateway_id       = "tgw-0000000000000011"
        profile                  = "P3"
        environment              = "Prod"
        perimeter_attachment_id  = "tgw-attach-0000000000000011"
        perimeter_route_table_id = "tgw-rtb-0000000000000011"
        workload_cidrs           = ["10.16.0.0/12"]
      }
    }
  }

  expect_failures = [var.transit_gateway_peering]
}

# ---------------------------------------------------------------------------
# routing
# ---------------------------------------------------------------------------
run "each_gateway_associates_the_peering_with_its_own_peering_route_table" {
  command = apply

  assert {
    condition     = aws_ec2_transit_gateway_route_table.requester.transit_gateway_id == "tgw-0000000000000001" && aws_ec2_transit_gateway_route_table.accepter.transit_gateway_id == "tgw-0000000000000011"
    error_message = "Each peering route table must be created on its own gateway"
  }
  assert {
    condition     = aws_ec2_transit_gateway_route_table_association.requester.transit_gateway_route_table_id == aws_ec2_transit_gateway_route_table.requester.id && aws_ec2_transit_gateway_route_table_association.requester.transit_gateway_attachment_id == aws_ec2_transit_gateway_peering_attachment_accepter.this.transit_gateway_attachment_id
    error_message = "The peering attachment must be associated with the requester's peering route table"
  }
  assert {
    condition     = aws_ec2_transit_gateway_route_table_association.accepter.transit_gateway_route_table_id == aws_ec2_transit_gateway_route_table.accepter.id && aws_ec2_transit_gateway_route_table_association.accepter.transit_gateway_attachment_id == aws_ec2_transit_gateway_peering_attachment_accepter.this.transit_gateway_attachment_id
    error_message = "The peering attachment must be associated with the accepter's peering route table"
  }
}

run "the_peering_route_tables_hold_only_the_own_workload_range_toward_the_own_perimeter" {
  command = apply

  assert {
    condition     = toset(keys(aws_ec2_transit_gateway_route.requester_workload)) == toset(["10.0.0.0/12"]) && aws_ec2_transit_gateway_route.requester_workload["10.0.0.0/12"].transit_gateway_attachment_id == "tgw-attach-0000000000000001" && aws_ec2_transit_gateway_route.requester_workload["10.0.0.0/12"].transit_gateway_route_table_id == aws_ec2_transit_gateway_route_table.requester.id
    error_message = "The requester's peering route table must only send the requester's workload range to its perimeter attachment"
  }
  assert {
    condition     = toset(keys(aws_ec2_transit_gateway_route.accepter_workload)) == toset(["10.16.0.0/12", "10.32.0.0/16"]) && alltrue([for r in values(aws_ec2_transit_gateway_route.accepter_workload) : r.transit_gateway_attachment_id == "tgw-attach-0000000000000011" && r.transit_gateway_route_table_id == aws_ec2_transit_gateway_route_table.accepter.id])
    error_message = "The accepter's peering route table must only send the accepter's workload ranges to its perimeter attachment"
  }
}

run "each_perimeter_route_table_sends_the_peer_range_over_the_peering" {
  command = apply

  assert {
    condition     = toset(keys(aws_ec2_transit_gateway_route.requester_perimeter)) == toset(["10.16.0.0/12", "10.32.0.0/16"]) && alltrue([for r in values(aws_ec2_transit_gateway_route.requester_perimeter) : r.transit_gateway_route_table_id == "tgw-rtb-0000000000000001" && r.transit_gateway_attachment_id == aws_ec2_transit_gateway_peering_attachment_accepter.this.transit_gateway_attachment_id])
    error_message = "The requester's perimeter route table must send the accepter's workload ranges to the peering attachment"
  }
  assert {
    condition     = toset(keys(aws_ec2_transit_gateway_route.accepter_perimeter)) == toset(["10.0.0.0/12"]) && aws_ec2_transit_gateway_route.accepter_perimeter["10.0.0.0/12"].transit_gateway_route_table_id == "tgw-rtb-0000000000000011" && aws_ec2_transit_gateway_route.accepter_perimeter["10.0.0.0/12"].transit_gateway_attachment_id == aws_ec2_transit_gateway_peering_attachment_accepter.this.transit_gateway_attachment_id
    error_message = "The accepter's perimeter route table must send the requester's workload range to the peering attachment"
  }
}

# ---------------------------------------------------------------------------
# naming_convention
# None of the resources has a name argument: the name is the Name tag (at most 256 characters).
# ---------------------------------------------------------------------------
run "naming_convention" {
  command = plan

  assert {
    condition     = aws_ec2_transit_gateway_peering_attachment.this.tags["Name"] == "g3dg-p3-tgwattach" && aws_ec2_transit_gateway_peering_attachment_accepter.this.tags["Name"] == "g3dg-p3-tgwattach"
    error_message = "The peering must be named <env>-<userDefinedString>-tgwattach on both gateways"
  }
  assert {
    condition     = aws_ec2_transit_gateway_route_table.requester.tags["Name"] == "g3dg-p3-requester-tgwrtb" && aws_ec2_transit_gateway_route_table.accepter.tags["Name"] == "g3dg-p3-accepter-tgwrtb"
    error_message = "The peering route tables must be named <env>-<userDefinedString>-<side>-tgwrtb"
  }
}

run "naming_convention_truncation_edge_case" {
  command = plan

  variables {
    env               = "-prod"
    userDefinedString = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  }

  assert {
    condition     = length(aws_ec2_transit_gateway_peering_attachment.this.tags["Name"]) <= 256 && !startswith(aws_ec2_transit_gateway_peering_attachment.this.tags["Name"], "-") && endswith(aws_ec2_transit_gateway_peering_attachment.this.tags["Name"], "-tgwattach")
    error_message = "The name must not exceed 256 characters, must not start with a hyphen and must keep its suffix after truncation"
  }
}

run "naming_custom_name_override" {
  command = plan

  variables {
    transit_gateway_peering = {
      name = "My-Custom-Name!"
      requester = {
        transit_gateway_id       = "tgw-0000000000000001"
        profile                  = "P3"
        environment              = "NonProd"
        perimeter_attachment_id  = "tgw-attach-0000000000000001"
        perimeter_route_table_id = "tgw-rtb-0000000000000001"
        workload_cidrs           = ["10.0.0.0/12"]
        route_table_name         = "My-Requester-Table!"
      }
      accepter = {
        transit_gateway_id       = "tgw-0000000000000011"
        profile                  = "P3"
        environment              = "Prod"
        perimeter_attachment_id  = "tgw-attach-0000000000000011"
        perimeter_route_table_id = "tgw-rtb-0000000000000011"
        workload_cidrs           = ["10.16.0.0/12"]
      }
    }
  }

  assert {
    condition     = aws_ec2_transit_gateway_peering_attachment.this.tags["Name"] == "my-custom-name"
    error_message = "transit_gateway_peering.name must override the auto-derived name, sanitized"
  }
  assert {
    condition     = aws_ec2_transit_gateway_route_table.requester.tags["Name"] == "my-requester-table" && aws_ec2_transit_gateway_route_table.accepter.tags["Name"] == "my-custom-name-accepter-tgwrtb"
    error_message = "route_table_name must override a route table name; the others derive from the custom name"
  }
}

run "a_very_long_custom_name_still_fits_a_route_table_name" {
  command = plan

  variables {
    transit_gateway_peering = {
      name = "yyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyy"
      requester = {
        transit_gateway_id       = "tgw-0000000000000001"
        profile                  = "P3"
        environment              = "NonProd"
        perimeter_attachment_id  = "tgw-attach-0000000000000001"
        perimeter_route_table_id = "tgw-rtb-0000000000000001"
        workload_cidrs           = ["10.0.0.0/12"]
      }
      accepter = {
        transit_gateway_id       = "tgw-0000000000000011"
        profile                  = "P3"
        environment              = "Prod"
        perimeter_attachment_id  = "tgw-attach-0000000000000011"
        perimeter_route_table_id = "tgw-rtb-0000000000000011"
        workload_cidrs           = ["10.16.0.0/12"]
      }
    }
  }

  assert {
    condition     = length(aws_ec2_transit_gateway_peering_attachment.this.tags["Name"]) <= 256 && length(aws_ec2_transit_gateway_route_table.requester.tags["Name"]) <= 256 && endswith(aws_ec2_transit_gateway_route_table.requester.tags["Name"], "-requester-tgwrtb")
    error_message = "A custom name at the limit must still produce route table names within 256 characters"
  }
}

# ---------------------------------------------------------------------------
# tags_are_merged_with_module_tag
# ---------------------------------------------------------------------------
run "tags_are_merged_with_module_tag" {
  command = plan

  variables {
    transit_gateway_peering = {
      tags = { owner = "team-x" }
      requester = {
        transit_gateway_id       = "tgw-0000000000000001"
        profile                  = "P3"
        environment              = "NonProd"
        perimeter_attachment_id  = "tgw-attach-0000000000000001"
        perimeter_route_table_id = "tgw-rtb-0000000000000001"
        workload_cidrs           = ["10.0.0.0/12"]
      }
      accepter = {
        transit_gateway_id       = "tgw-0000000000000011"
        profile                  = "P3"
        environment              = "Prod"
        perimeter_attachment_id  = "tgw-attach-0000000000000011"
        perimeter_route_table_id = "tgw-rtb-0000000000000011"
        workload_cidrs           = ["10.16.0.0/12"]
      }
    }
  }

  assert {
    condition     = aws_ec2_transit_gateway_peering_attachment.this.tags["environment"] == "test" && aws_ec2_transit_gateway_peering_attachment.this.tags["owner"] == "team-x" && aws_ec2_transit_gateway_peering_attachment.this.tags["module"] == "terraform-aws-caf-transit_gateway_peering"
    error_message = "ESLZ tags, the object's tags and the module tag must all be applied"
  }
  assert {
    condition     = aws_ec2_transit_gateway_route_table.accepter.tags["module"] == "terraform-aws-caf-transit_gateway_peering" && aws_ec2_transit_gateway_peering_attachment_accepter.this.tags["owner"] == "team-x"
    error_message = "Every resource must carry the merged tags"
  }
}
