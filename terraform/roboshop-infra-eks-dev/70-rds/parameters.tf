resource "aws_ssm_parameter" "rds_endpoint" {
  name  = "/${var.project}/${var.environment}/rds_endpoint"
  type  = "String"
  value = module.db.this_db_instance_endpoint_address
  overwrite = true
}