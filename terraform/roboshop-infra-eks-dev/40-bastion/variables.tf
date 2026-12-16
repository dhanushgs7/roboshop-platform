variable "project" {
    default = "roboshop"
}

variable "environment" {
    default = "dev"
}

variable "bastion_instance_type" {
    default = "t3.micro"
}

variable "bastion_ami" {
    default = null # Optional pinned Amazon Linux 2023 AMI
}

variable "aws_region" {
  description = "AWS region for this stack"
  type        = string
  default     = "us-east-1"
}
