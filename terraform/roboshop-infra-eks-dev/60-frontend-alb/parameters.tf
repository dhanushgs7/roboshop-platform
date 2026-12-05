resource "aws_ssm_parameter" "frontend_alb_arn" {
  name  = "/${var.project}/${var.environment}/frontend_alb_arn"
  type  = "String"
  value = aws_lb.public_alb.arn
  overwrite = true
}

resource "aws_ssm_parameter" "frontend_alb_dns" {
  name  = "/${var.project}/${var.environment}/frontend_alb_dns"
  type  = "String"
  value = aws_lb.public_alb.dns_name
  overwrite = true
}
