resource "aws_ssm_parameter" "frontend_alb_arn" {
  name  = "/${var.project}/${var.environment}/frontend_alb_arn"
  type  = "String"
  value = aws_lb.public_alb.arn

}

resource "aws_ssm_parameter" "frontend_alb_dns" {
  name  = "/${var.project}/${var.environment}/frontend_alb_dns"
  type  = "String"
  value = aws_lb.public_alb.dns_name

}

resource "aws_ssm_parameter" "frontend_target_group_arn" {
  name  = "/${var.project}/${var.environment}/frontend_target_group_arn"
  type  = "String"
  value = aws_lb_target_group.frontend.arn
}
