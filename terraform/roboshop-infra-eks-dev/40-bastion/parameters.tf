resource "aws_ssm_parameter" "bastion_ip" {
  name  = "/${var.project}/${var.environment}/bastion_ip"
  type  = "String"
  value = aws_instance.bastion.public_ip
  overwrite = true
}
