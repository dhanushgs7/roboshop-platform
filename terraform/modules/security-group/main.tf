# Preserve the existing module.sg[index].aws_security_group.main resource address.
# Egress is scoped to VPC traffic; only explicitly listed infrastructure groups
# need internet HTTPS for EKS, SSM, Git/ECR registries and package downloads.
locals {
  name         = "${var.project}-${var.environment}-${var.sg_name}"
  internet_tls = contains(["eks-node", "eks-control-plane", "bastion", "jenkins", "jenkins-agent", "runner", "sonar"], var.sg_name)
  alb          = var.sg_name == "public-alb"
}

resource "aws_security_group" "main" {
  name        = local.name
  description = "Allow traffic for ${var.sg_name} project ${var.project} in ${var.environment}"
  vpc_id      = var.vpc_id

  # Separate ingress rules remain managed by the 20-sg-rules stack.
  egress {
    description = "Private VPC traffic (ALB only forwards HTTP to frontend)"
    from_port   = local.alb ? 8080 : 0
    to_port     = local.alb ? 8080 : 0
    protocol    = local.alb ? "tcp" : "-1"
    cidr_blocks = [var.vpc_cidr]
  }

  dynamic "egress" {
    for_each = local.internet_tls ? [1] : []
    content {
      description = "HTTPS to external AWS and software services; no unrestricted all-port egress"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  tags = {
    Project     = var.project
    Environment = var.environment
    Terraform   = "true"
    Name        = local.name
  }
}
