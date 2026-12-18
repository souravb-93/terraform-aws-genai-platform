variable "role_name" {
  type    = string
  default = "github-deploy"
}

variable "create_provider" {
  description = "Create the GitHub OIDC provider. Only one may exist per account."
  type        = bool
  default     = true
}

variable "allowed_subjects" {
  description = "Token subjects allowed to assume the role, e.g. [\"repo:acme/app:ref:refs/heads/main\"]. Wildcards are refused: name the repository and the branch or environment."
  type        = list(string)
  validation {
    condition = length(var.allowed_subjects) > 0 && alltrue([
      for s in var.allowed_subjects :
      can(regex("^repo:[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+:(ref:refs/(heads|tags)/[^*]+|environment:[^*]+)$", s))
    ])
    error_message = "Each subject must be repo:OWNER/REPO:ref:refs/heads/BRANCH (or tags/...) or repo:OWNER/REPO:environment:NAME, with no wildcard."
  }
}

variable "ecr_repository_arn" {
  type = string
}

variable "ecs_service_arn" {
  type = string
}

variable "pass_role_arns" {
  description = "The execution and task role ARNs the deploy may hand to ECS."
  type        = list(string)
}

variable "tags" {
  type    = map(string)
  default = {}
}
