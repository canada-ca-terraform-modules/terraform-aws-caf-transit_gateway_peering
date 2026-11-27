# Changelog

All notable changes to this module are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
This file must be updated as part of every change to this module.

## [Unreleased]

## [1.0.0]

### Added

- Initial release: one `aws_ec2_transit_gateway_peering_attachment` and its accepter per module instance, declared with a single `transit_gateway_peering = each.value`, a peering route table per gateway with its association and static routes to the gateway's own perimeter attachment, and a static route in each perimeter route table for the other environment's workload range.
- Rejects a peering of gateways of different profiles or of the same environment.
