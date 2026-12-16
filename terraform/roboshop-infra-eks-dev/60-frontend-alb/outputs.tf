output "frontend_alb_arn" {
    value = aws_lb.public_alb.arn
}

output "frontend_alb_dns" {
    value = aws_lb.public_alb.dns_name
}

output "frontend_target_group_arn" {
  value = aws_lb_target_group.frontend.arn
}
