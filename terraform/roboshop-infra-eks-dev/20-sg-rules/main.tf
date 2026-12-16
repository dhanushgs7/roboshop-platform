# Frontend ALB: the only internet-facing application entry point.
resource "aws_security_group_rule" "public_alb_https" {
  type              = "ingress"
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = local.public_alb_sg_id
}

resource "aws_security_group_rule" "public_alb_http" {
  type              = "ingress"
  from_port         = 80
  to_port           = 80
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = local.public_alb_sg_id
}

# Private API access via SSM bastion and optional read-only runner.
resource "aws_security_group_rule" "eks_control_plane_bastion" {
  type                     = "ingress"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  source_security_group_id = local.bastion_sg_id
  security_group_id        = local.eks_control_plane_sg_id
}

resource "aws_security_group_rule" "eks_control_plane_runner" {
  type                     = "ingress"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  source_security_group_id = local.runner_sg_id
  security_group_id        = local.eks_control_plane_sg_id
}

resource "aws_security_group_rule" "eks_control_plane_nodes" {
  type                     = "ingress"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  source_security_group_id = local.eks_node_sg_id
  security_group_id        = local.eks_control_plane_sg_id
}

# Control plane to kubelet and admission webhooks; node-to-node CNI workload traffic.
resource "aws_security_group_rule" "eks_nodes_control_plane" {
  type                     = "ingress"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  source_security_group_id = local.eks_control_plane_sg_id
  security_group_id        = local.eks_node_sg_id
}

resource "aws_security_group_rule" "eks_nodes_self" {
  type              = "ingress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  self              = true
  security_group_id = local.eks_node_sg_id
}

resource "aws_security_group_rule" "eks_frontend_alb" {
  type                     = "ingress"
  from_port                = 8080
  to_port                  = 8080
  protocol                 = "tcp"
  source_security_group_id = local.public_alb_sg_id
  security_group_id        = local.eks_node_sg_id
}

# Optional RDS is reachable by the EKS nodes, not the internet or bastion CIDR.
resource "aws_security_group_rule" "mysql_eks" {
  type                     = "ingress"
  from_port                = 3306
  to_port                  = 3306
  protocol                 = "tcp"
  source_security_group_id = local.eks_node_sg_id
  security_group_id        = local.mysql_sg_id
}

# Jenkins/Sonar/runner administration: use SSM port forwarding, no public inbound ports.
