variable "name" {
  type = string
}

variable "model_ids" {
  description = "Foundation model ids the workload may invoke, for example anthropic.claude-3-5-sonnet-20241022-v2:0."
  type        = list(string)
  validation {
    condition     = length(var.model_ids) > 0 && alltrue([for m in var.model_ids : m != "*" && !strcontains(m, "*")])
    error_message = "List specific model ids; wildcards are not accepted."
  }
}

variable "inference_profile_ids" {
  description = "Cross-region inference profile ids, such as us.anthropic.claude-3-5-sonnet-20241022-v2:0."
  type        = list(string)
  default     = []
}

variable "enable_invocation_logging" {
  description = "Log prompts and responses to an encrypted CloudWatch log group (one per account and region)."
  type        = bool
  default     = true
}

variable "kms_key_arn" {
  type = string
}

variable "log_retention_days" {
  type    = number
  default = 365
}

variable "tags" {
  type    = map(string)
  default = {}
}
