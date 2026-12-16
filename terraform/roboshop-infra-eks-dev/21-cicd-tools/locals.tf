locals {
  private_subnet_ids = split(",", data.aws_ssm_parameter.private_subnet_ids.value)
  common_name        = "${var.project}-${var.environment}"
}
