variable "name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  description = "Private subnets, in at least two availability zones."
  type        = list(string)
  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "Give at least two subnets."
  }
}

variable "allowed_security_group_ids" {
  description = "Security groups that may connect on 5432 (the application's)."
  type        = list(string)
}

variable "kms_key_arn" {
  type = string
}

variable "engine_version" {
  description = "PostgreSQL version. pgvector needs 15.2 or newer on RDS; check the current list with `aws rds describe-db-engine-versions`."
  type        = string
  default     = "16.4"
}

variable "instance_class" {
  type    = string
  default = "db.t4g.medium"
}

variable "allocated_storage_gb" {
  type    = number
  default = 50
}

variable "max_allocated_storage_gb" {
  description = "Storage autoscaling ceiling."
  type        = number
  default     = 200
}

variable "database_name" {
  type    = string
  default = "app"
}

variable "master_username" {
  type    = string
  default = "app_admin"
}

variable "multi_az" {
  type    = bool
  default = true
}

variable "backup_retention_days" {
  type    = number
  default = 14
}

variable "deletion_protection" {
  type    = bool
  default = true
}

variable "slow_query_ms" {
  description = "Log statements slower than this."
  type        = number
  default     = 500
}

variable "tags" {
  type    = map(string)
  default = {}
}
