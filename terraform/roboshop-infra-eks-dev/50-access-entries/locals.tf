locals {
    eks_cluster_name = data.aws_ssm_parameter.eks_cluster_name.value
    bastion_iam_role_arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.project}-${var.environment}-bastion-eks-role"
    runner_iam_role_arn  = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.project}-${var.environment}-runner-eks-role"
}

data "aws_caller_identity" "current" {}
