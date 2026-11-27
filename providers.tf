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
