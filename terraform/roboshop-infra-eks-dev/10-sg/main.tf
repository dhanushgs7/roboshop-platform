module "sg" {
  count       = length(var.sg_names)
  source      = "git::https://github.com/daws-90s/terraform-aws-sg.git?ref=78e32477b6423e54860ed50608e9836b4a04e262"
  project     = var.project
  environment = var.environment
  vpc_id      = local.vpc_id
  sg_name     = replace(var.sg_names[count.index], "_", "-")
}
