# Optional IRSA for AWS Load Balancer Controller (policy from its v2.13.4 release).
data "aws_iam_policy_document" "alb_assume_role" {
  count = var.enable_alb_controller ? 1 : 0
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [module.eks.oidc_provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "${module.eks.oidc_provider}:sub"
      values   = ["system:serviceaccount:kube-system:aws-load-balancer-controller"]
    }
    condition {
      test     = "StringEquals"
      variable = "${module.eks.oidc_provider}:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}
resource "aws_iam_role" "alb_controller" {
  count              = var.enable_alb_controller ? 1 : 0
  name               = "${var.project}-${var.environment}-alb-controller"
  assume_role_policy = data.aws_iam_policy_document.alb_assume_role[0].json
}
resource "aws_iam_policy" "alb_controller" {
  count  = var.enable_alb_controller ? 1 : 0
  name   = "${var.project}-${var.environment}-alb-controller"
  policy = file("${path.module}/alb-controller-policy.json")
}
resource "aws_iam_role_policy_attachment" "alb_controller" {
  count      = var.enable_alb_controller ? 1 : 0
  role       = aws_iam_role.alb_controller[0].name
  policy_arn = aws_iam_policy.alb_controller[0].arn
}
