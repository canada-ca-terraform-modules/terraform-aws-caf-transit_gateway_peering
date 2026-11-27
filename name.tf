## Names follow Documentation/Standards/AWS-Naming-and-Tagging-Suffixes.md: <env>-<userDefinedString>-<suffix>
## (tgwattach for the peering attachment, tgwrtb for a peering route table), lowercase letters, digits and hyphens.
## None of these resources has a name argument: the name is the Name tag, which holds at most 256 characters.
## The base is capped at 100 so that "<base>-tgwattach" fits; a custom name is capped at 256, and the base of a
## route table name at 230 so that "<base>-requester-tgwrtb" fits.
locals {
  name-regex     = "/[^0-9a-z-]/"
  env-compliant  = replace(lower(var.env), local.name-regex, "")
  name-compliant = replace(lower(var.userDefinedString), local.name-regex, "")

  # Truncate, then trim: the cut (or an empty env) can leave a leading/trailing hyphen.
  base-name-auto = trim(substr("${local.env-compliant}-${local.name-compliant}", 0, 100), "-")

  peering-name-custom = trim(substr(replace(try(lower(var.transit_gateway_peering.name), ""), local.name-regex, ""), 0, 256), "-")
  peering-name        = local.peering-name-custom != "" ? local.peering-name-custom : "${local.base-name-auto}-tgwattach"
  base-name           = local.peering-name-custom != "" ? local.peering-name-custom : local.base-name-auto

  route-table-names = {
    for side in ["requester", "accepter"] : side => (
      trim(substr(replace(try(lower(var.transit_gateway_peering[side].route_table_name), ""), local.name-regex, ""), 0, 256), "-") != ""
      ? trim(substr(replace(try(lower(var.transit_gateway_peering[side].route_table_name), ""), local.name-regex, ""), 0, 256), "-")
      : "${trim(substr(local.base-name, 0, 230), "-")}-${side}-tgwrtb"
    )
  }
}
