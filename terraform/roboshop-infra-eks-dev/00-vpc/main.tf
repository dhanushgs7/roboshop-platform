module "vpc" {
  source              = "git::https://github.com/daws-90s/terraform-aws-vpc.git?ref=da527ad867816ae148a0978969fb256a0647fa2e"
  project             = var.project
  environment         = var.environment
  is_peering_required = false
}
