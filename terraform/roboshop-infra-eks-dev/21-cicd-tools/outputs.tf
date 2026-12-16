output "ecr_repository_urls" {
  value = { for service, repo in aws_ecr_repository.service : service => repo.repository_url }
}
output "jenkins_instance_id" {
  value = try(aws_instance.jenkins[0].id, null)
}
