variable "project" {
    default = "roboshop"
}

variable "environment" {
    default = "dev"
}

variable "eks_version" {
    default = "1.36"
}

variable "enable_blue" {
    default = true
}

variable "blue_version" {
    default = "1.36"
}

variable "enable_green" {
    default = false
}

variable "green_version" {
    default = "1.35"
}

variable "aws_region" {
  description = "AWS region for this stack"
  type        = string
  default     = "us-east-1"
}

variable "enable_alb_controller" {
  description = "Opt in to IAM for the optional AWS Load Balancer Controller"
  type        = bool
  default     = false
}
