terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 7.0"
    }
  }
}

provider "aws" {
  region = var.region
  default_tags {
    tags = local.tags
  }
}

locals {
  name = var.name
  tags = {
    Project   = var.name
    ManagedBy = "terraform"
  }
}

module "kms" {
  source = "../../modules/kms"
  name   = local.name
  tags   = local.tags
}

module "network" {
  source             = "../../modules/network"
  name               = local.name
  kms_key_arn        = module.kms.key_arn
  single_nat_gateway = var.single_nat_gateway
  tags               = local.tags
}

module "ecr" {
  source      = "../../modules/ecr"
  name        = local.name
  kms_key_arn = module.kms.key_arn
  tags        = local.tags
}

module "bedrock" {
  source                = "../../modules/bedrock"
  name                  = local.name
  model_ids             = var.bedrock_model_ids
  inference_profile_ids = var.bedrock_inference_profile_ids
  kms_key_arn           = module.kms.key_arn
  tags                  = local.tags
}

module "database" {
  source                     = "../../modules/database"
  name                       = local.name
  vpc_id                     = module.network.vpc_id
  subnet_ids                 = module.network.private_subnet_ids
  allowed_security_group_ids = [module.service.tasks_security_group_id]
  kms_key_arn                = module.kms.key_arn
  multi_az                   = var.database_multi_az
  deletion_protection        = var.deletion_protection
  tags                       = local.tags
}

module "service" {
  source              = "../../modules/service"
  name                = local.name
  vpc_id              = module.network.vpc_id
  public_subnet_ids   = module.network.public_subnet_ids
  private_subnet_ids  = module.network.private_subnet_ids
  image               = "${module.ecr.repository_url}:${var.image_tag}"
  certificate_arn     = var.certificate_arn
  kms_key_arn         = module.kms.key_arn
  desired_count       = var.desired_count
  deletion_protection = var.deletion_protection
  task_policy_arns    = [module.bedrock.invoke_policy_arn]

  environment = {
    BEDROCK_MODEL_ID = var.bedrock_model_ids[0]
    AWS_REGION       = var.region
    DB_HOST          = module.database.address
    DB_NAME          = module.database.database_name
  }
  # Only the credentials are secret. ECS injects them from Secrets Manager when the task starts.
  secrets = {
    DB_USER     = "${module.database.master_secret_arn}:username::"
    DB_PASSWORD = "${module.database.master_secret_arn}:password::"
  }

  database_security_group_id = module.database.security_group_id
  tags                       = local.tags
}

module "github_oidc" {
  source             = "../../modules/github_oidc"
  create_provider    = var.create_github_oidc_provider
  allowed_subjects   = var.github_subjects
  ecr_repository_arn = module.ecr.repository_arn
  ecs_service_arn    = module.service.service_arn
  pass_role_arns     = [module.service.execution_role_arn, module.service.task_role_arn]
  tags               = local.tags
}
