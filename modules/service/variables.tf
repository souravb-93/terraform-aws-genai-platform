variable "name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "image" {
  description = "Full image reference, for example 123456789012.dkr.ecr.us-east-1.amazonaws.com/app:abc123."
  type        = string
}

variable "container_port" {
  type    = number
  default = 8000
}

variable "health_check_path" {
  type    = string
  default = "/health"
}

variable "certificate_arn" {
  description = "ACM certificate for the HTTPS listener. There is no plain-HTTP mode."
  type        = string
}

variable "allowed_ingress_cidrs" {
  description = "Who may reach the load balancer. Narrow this for an internal tool."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "kms_key_arn" {
  type = string
}

variable "waf_acl_arn" {
  description = "Optional AWS WAFv2 web ACL (regional) to attach to the load balancer."
  type        = string
  default     = null
}

variable "access_log_retention_days" {
  description = "How long load balancer access logs are kept."
  type        = number
  default     = 90
}

variable "environment" {
  description = "Plain environment variables. Do not put secrets here."
  type        = map(string)
  default     = {}
}

variable "secrets" {
  description = "Environment variable name to Secrets Manager ARN (optionally with :json-key::). Injected at start, never stored in the task definition as text."
  type        = map(string)
  default     = {}
}

variable "task_policy_arns" {
  description = "Managed policies for the task role, for example the Bedrock invoke policy."
  type        = list(string)
  default     = []
}

variable "database_security_group_id" {
  description = "If set, the tasks may open connections to this security group on 5432."
  type        = string
  default     = null
}

variable "cpu" {
  type    = number
  default = 512
}

variable "memory" {
  type    = number
  default = 1024
}

variable "cpu_architecture" {
  type    = string
  default = "ARM64"
  validation {
    condition     = contains(["ARM64", "X86_64"], var.cpu_architecture)
    error_message = "cpu_architecture must be ARM64 or X86_64."
  }
}

variable "desired_count" {
  description = "Initial task count. After the first apply the pipeline and autoscaling own it."
  type        = number
  default     = 2
}

variable "min_count" {
  type    = number
  default = 2
}

variable "max_count" {
  type    = number
  default = 6
}

variable "deletion_protection" {
  type    = bool
  default = true
}

variable "log_retention_days" {
  type    = number
  default = 365
}

variable "tags" {
  type    = map(string)
  default = {}
}
