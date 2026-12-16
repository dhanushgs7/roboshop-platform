resource "aws_iam_role" "jenkins" {
  count = var.enable_jenkins ? 1 : 0
  name  = "${local.common_name}-jenkins"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = "ec2.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
}

resource "aws_iam_instance_profile" "jenkins" {
  count = var.enable_jenkins ? 1 : 0
  name  = "${local.common_name}-jenkins"
  role  = aws_iam_role.jenkins[0].name
}

resource "aws_iam_role_policy_attachment" "jenkins_ssm" {
  count      = var.enable_jenkins ? 1 : 0
  role       = aws_iam_role.jenkins[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "jenkins_ecr" {
  count = var.enable_jenkins ? 1 : 0
  name  = "ecr-release-push"
  role  = aws_iam_role.jenkins[0].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = ["ecr:GetAuthorizationToken"], Resource = "*" },
      { Effect = "Allow", Action = [
        "ecr:BatchCheckLayerAvailability", "ecr:CompleteLayerUpload", "ecr:GetDownloadUrlForLayer",
        "ecr:BatchGetImage", "ecr:InitiateLayerUpload", "ecr:PutImage", "ecr:UploadLayerPart", "ecr:DescribeImages"
      ], Resource = [for repo in aws_ecr_repository.service : repo.arn] }
    ]
  })
}
