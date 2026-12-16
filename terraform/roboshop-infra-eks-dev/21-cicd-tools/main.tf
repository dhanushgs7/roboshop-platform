resource "aws_ecr_repository" "service" {
  for_each             = var.ecr_services
  name                 = "${var.project}/${each.key}"
  image_tag_mutability = "IMMUTABLE"
  force_delete         = false
  image_scanning_configuration {
    scan_on_push = true
  }
  encryption_configuration {
    encryption_type = "AES256"
  }
}

resource "aws_ecr_lifecycle_policy" "service" {
  for_each   = aws_ecr_repository.service
  repository = each.value.name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Expire untagged images after seven days; preserve tagged release history"
      selection    = { tagStatus = "untagged", countType = "sinceImagePushed", countUnit = "days", countNumber = 7 }
      action       = { type = "expire" }
    }]
  })
}

resource "aws_instance" "jenkins" {
  count                       = var.enable_jenkins ? 1 : 0
  ami                         = coalesce(var.jenkins_ami_id, data.aws_ami.al2023.id)
  instance_type               = var.jenkins_instance_type
  subnet_id                   = local.private_subnet_ids[0]
  vpc_security_group_ids      = [data.aws_ssm_parameter.jenkins_sg_id.value]
  associate_public_ip_address = false
  iam_instance_profile        = aws_iam_instance_profile.jenkins[0].name
  metadata_options {
    http_tokens = "required"
  }
  root_block_device {
    encrypted   = true
    volume_type = "gp3"
    volume_size = 30
  }
  user_data = <<-EOF
    #!/bin/bash
    set -eux
    dnf install -y docker git java-21-amazon-corretto-headless python3
    systemctl enable --now docker
  EOF
  tags      = { Name = "${local.common_name}-jenkins", ManagedBy = "terraform" }
}
