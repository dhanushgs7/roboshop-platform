variable "project" {
  default = "roboshop"
}

variable "environment" {
  default = "dev"
}

variable "domain_name" {
  type        = string
  description = "Registered domain delegated to Route 53"
}

variable "zone_id" {
  type        = string
  description = "Public Route 53 hosted zone ID"
}

variable "aws_region" {
  description = "AWS region for this stack"
  type        = string
  default     = "us-east-1"
}
