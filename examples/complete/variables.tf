variable "region" {
  type    = string
  default = "us-east-1"
}

variable "name" {
  description = "Prefix for every resource."
  type        = string
  default     = "genai-platform"
}

variable "certificate_arn" {
  description = "ACM certificate in the same region, for the HTTPS listener."
  type        = string
}

variable "github_subjects" {
  description = "Who may deploy, e.g. [\"repo:OWNER/REPO:ref:refs/heads/main\"]."
  type        = list(string)
}

variable "create_github_oidc_provider" {
  description = "Set to false if the account already has the GitHub OIDC provider."
  type        = bool
  default     = true
}

variable "bedrock_model_ids" {
  description = "Foundation models the service may invoke. Enable model access for them in the Bedrock console first."
  type        = list(string)
  default     = ["anthropic.claude-3-5-sonnet-20241022-v2:0"]
}

variable "bedrock_inference_profile_ids" {
  type    = list(string)
  default = []
}

variable "image_tag" {
  description = "Tag of the image to run. Push one before the first apply of the service (see the README)."
  type        = string
  default     = "bootstrap"
}

variable "desired_count" {
  type    = number
  default = 2
}

variable "single_nat_gateway" {
  description = "false gives one NAT gateway per availability zone."
  type        = bool
  default     = true
}

variable "database_multi_az" {
  type    = bool
  default = true
}

variable "deletion_protection" {
  description = "Protects the database and load balancer. Turn off only for a throwaway environment."
  type        = bool
  default     = true
}
