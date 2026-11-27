terraform {
  required_version = ">= 1.9"
  required_providers {
    aws = {
      source                = "hashicorp/aws"
      version               = "~> 6.68"
      configuration_aliases = [aws.accepter]
    }
  }
}

variable "transit_gateway_peerings" {
  description = "Transit gateway peerings (and the routing on both gateways) to deploy, keyed by name"
  type        = any
  default     = {}
}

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
