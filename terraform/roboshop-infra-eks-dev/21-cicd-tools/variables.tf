variable "project" {
  type    = string
  default = "roboshop"
}
variable "environment" {
  type    = string
  default = "dev"
}
variable "aws_region" {
  type    = string
  default = "us-east-1"
}
variable "enable_jenkins" {
  description = "Opt in to a billable private Jenkins host"
  type        = bool
  default     = false
}
variable "jenkins_instance_type" {
  type    = string
  default = "t3.medium"
}
variable "jenkins_ami_id" {
  description = "Override the Amazon Linux 2023 AMI for reproducible rebuilds, or use latest."
  type        = string
  default     = null
}
variable "ecr_services" {
  type    = set(string)
  default = ["catalogue", "user", "cart", "shipping", "payment", "frontend", "dispatch"]
}
