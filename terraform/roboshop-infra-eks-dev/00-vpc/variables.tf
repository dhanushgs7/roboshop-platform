variable "project" {
    default = "roboshop"
}

variable "environment" {
    default = "dev"
}

variable "aws_region" {
  description = "AWS region for this stack"
  type        = string
  default     = "us-east-1"
}
