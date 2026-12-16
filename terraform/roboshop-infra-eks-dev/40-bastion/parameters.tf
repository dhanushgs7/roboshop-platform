resource "aws_ssm_parameter" "bastion_instance_id" {
  name  = "/${var.project}/${var.environment}/bastion_instance_id"
  type  = "String"
  value = aws_instance.bastion.id
}
