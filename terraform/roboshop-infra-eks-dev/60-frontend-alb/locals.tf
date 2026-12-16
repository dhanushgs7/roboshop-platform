locals {
    common_tags = { Project = var.project, Environment = var.environment, ManagedBy = "terraform" }
    vpc_id         = data.aws_ssm_parameter.vpc_id.value
    public_subnet_ids = split(",", data.aws_ssm_parameter.public_subnet_ids.value)
    public_alb_sg_id   = data.aws_ssm_parameter.public_alb_sg_id.value
    certificate_arn = data.aws_ssm_parameter.acm_cert_arn.value
    common_name     = "${var.project}-${var.environment}"
}
