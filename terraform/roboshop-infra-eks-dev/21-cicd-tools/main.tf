module "jenkins" {
  source = "git::https://github.com/daws-90s/terraform-aws-jenkins.git?ref=main"
  project = var.project
  environment = var.environment
  vpc_id = local.vpc_id
  subnet_ids = local.private_subnet_ids
  instance_type = "t3.micro"
  iam_role_name = "jenkins-eks-role"
  ssh_key_name = "jenkins-ssh-key"
}

module "jenkins_agent" {
  source = "git::https://github.com/daws-90s/terraform-aws-jenkins-agent.git?ref=main"
  project = var.project
  environment = var.environment
  vpc_id = local.vpc_id
  subnet_ids = local.private_subnet_ids
  instance_type = "t3.micro"
  iam_role_name = "jenkins-agent-eks-role"
  ssh_key_name = "jenkins-ssh-key"
}