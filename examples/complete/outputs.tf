output "alb_dns_name" {
  description = "Point your DNS name (CNAME or alias) at this."
  value       = module.service.alb_dns_name
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}

output "deploy_role_arn" {
  description = "Set as the GitHub repository variable AWS_DEPLOY_ROLE_ARN."
  value       = module.github_oidc.role_arn
}

output "ecs_cluster" {
  value = module.service.cluster_name
}

output "ecs_service" {
  value = module.service.service_name
}

output "db_master_secret_arn" {
  value = module.database.master_secret_arn
}
