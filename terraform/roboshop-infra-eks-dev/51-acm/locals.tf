locals {
  common_tags     = { Project = var.project, Environment = var.environment, ManagedBy = "terraform" }
  certificate_arn = aws_acm_certificate.roboshop.arn
}
