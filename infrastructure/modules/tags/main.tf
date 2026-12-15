locals {
  mandatory_tags = {
    Project   = var.project
    Owner     = var.owner
    Env       = var.env
    ExpiresOn = var.expires_on
  }

  # Mandatory tags are placed second so extra_tags cannot overwrite required cost-policy keys.
  tags = merge(var.extra_tags, local.mandatory_tags)
}
