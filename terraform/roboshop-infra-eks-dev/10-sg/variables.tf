variable "project" {
    default = "roboshop"
}

variable "environment" {
    default = "dev"
}

variable "sg_names" {
    type = list(string)
    default = [
        "mongodb", "redis", "mysql", "rabbitmq",
        "public_alb",
        "bastion",
        "eks_control_plane",
        "eks_node",
        "jenkins", "jenkins_agent", "sonar",
        "runner"
    ]
}

variable "aws_region" {
  description = "AWS region for this stack"
  type        = string
  default     = "us-east-1"
}
