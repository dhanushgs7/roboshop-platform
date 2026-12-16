resource "aws_iam_instance_profile" "bastion" {
  name = "${local.common_name}-bastion-instance-profile"
  role = aws_iam_role.bastion_role.name
}

resource "aws_iam_role" "bastion_role" {
  name = "${local.common_name}-bastion-eks-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "bastion_ssm" {
  role       = aws_iam_role.bastion_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_instance" "bastion" {
  ami                         = coalesce(var.bastion_ami, data.aws_ami.al2023.id)
  instance_type               = var.bastion_instance_type
  vpc_security_group_ids      = [local.bastion_sg_id]
  subnet_id                   = local.private_subnet_id
  iam_instance_profile        = aws_iam_instance_profile.bastion.name
  associate_public_ip_address = false
  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    encrypted   = true
    volume_size = 20
    volume_type = "gp3"
    tags = merge(
      {
        Name = "${local.common_name}-bastion"
      },
      local.common_tags
    )
  }

  tags = merge(
    {
      Name = "${local.common_name}-bastion"
    },
    local.common_tags
  )
}

resource "aws_iam_role" "runner_role" {
  name = "${local.common_name}-runner-eks-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}


data "aws_partition" "current" {}

locals {
  cluster_arn = "arn:${data.aws_partition.current.partition}:eks:${var.aws_region}:${data.aws_caller_identity.current.account_id}:cluster/${local.eks_cluster_name}"
}

resource "aws_iam_role_policy" "bastion_describe" {
  role = aws_iam_role.bastion_role.id
  name = "describe-roboshop-cluster"
  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Action = "eks:DescribeCluster", Resource = local.cluster_arn }]
  })
}

resource "aws_iam_role_policy" "runner_describe" {
  role = aws_iam_role.runner_role.id
  name = "describe-roboshop-cluster"
  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Action = "eks:DescribeCluster", Resource = local.cluster_arn }]
  })
}
