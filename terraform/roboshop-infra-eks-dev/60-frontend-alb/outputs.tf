output "frontend_alb_arn" {
    value = aws_lb.public_alb.arn
}

output "frontend_alb_dns" {
    value = aws_lb.public_alb.dns_name
}
