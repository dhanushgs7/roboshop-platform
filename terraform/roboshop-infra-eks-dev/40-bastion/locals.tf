locals {
    vpc_id               = data.aws_ssm_parameter.vpc_id.value
    public_subnet_ids    = split(",", data.aws_ssm_parameter.public_subnet_ids.value)
    public_subnet_id     = local.public_subnet_ids[0]
    bastion_sg_id        = data.aws_ssm_parameter.bastion_sg_id.value
    eks_cluster_name     = data.aws_ssm_parameter.eks_cluster_name.value
    common_name          = "${var.project}-${var.environment}"
    common_tags = {
        Project     = var.project
        Environment = var.environment
        ManagedBy   = "terraform"
    }
    bastion_iam_role_arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/bastion-eks-role"
    runner_iam_role_arn  = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/runner-eks-role"
}
