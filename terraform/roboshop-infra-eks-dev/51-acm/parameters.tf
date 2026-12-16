resource "aws_ssm_parameter" "acm_cert_arn" {
  name  = "/${var.project}/${var.environment}/acm_cert_arn"
  type  = "String"
  value = aws_acm_certificate_validation.roboshop.certificate_arn

}
