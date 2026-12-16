data "aws_vpc" "selected" {
  id = local.vpc_id
}

module "sg" {
  count       = length(var.sg_names)
  source      = "../../modules/security-group"
  project     = var.project
  environment = var.environment
  vpc_id      = local.vpc_id
  vpc_cidr    = data.aws_vpc.selected.cidr_block
  sg_name     = replace(var.sg_names[count.index], "_", "-")
}
