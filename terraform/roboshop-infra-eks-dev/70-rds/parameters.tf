resource "aws_ssm_parameter" "rds_endpoint" {
  name  = "/${var.project}/${var.environment}/rds_endpoint"
  type  = "String"
  value = module.db.db_instance_address

}
