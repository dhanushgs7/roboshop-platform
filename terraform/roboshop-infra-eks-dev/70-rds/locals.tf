locals {
    vpc_id                   = data.aws_ssm_parameter.vpc_id.value
    database_subnet_ids      = split(",", data.aws_ssm_parameter.database_subnet_ids.value)
    database_subnet_group_name = data.aws_ssm_parameter.database_subnet_group_name.value
    mysql_sg_id              = data.aws_ssm_parameter.mysql_sg_id.value
    common_name              = "${var.project}-${var.environment}"
}