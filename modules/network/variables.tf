variable "name" {
  type = string
}

variable "cidr" {
  description = "VPC CIDR. Must be /16 to /20 so it can be split into 16 subnets."
  type        = string
  default     = "10.20.0.0/16"
  validation {
    condition     = can(cidrhost(var.cidr, 0)) && tonumber(split("/", var.cidr)[1]) <= 20
    error_message = "cidr must be a valid block of /20 or larger."
  }
}

variable "az_count" {
  description = "Availability zones to use (2 or 3)."
  type        = number
  default     = 2
  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "az_count must be 2 or 3."
  }
}

variable "single_nat_gateway" {
  description = "One shared NAT gateway (cheaper, one AZ's failure cuts outbound traffic) or one per AZ."
  type        = bool
  default     = true
}

variable "enable_interface_endpoints" {
  description = "Create private endpoints for Bedrock, Secrets Manager, ECR and CloudWatch Logs."
  type        = bool
  default     = true
}

variable "extra_interface_endpoints" {
  description = "More interface endpoint service names, such as \"sts\"."
  type        = list(string)
  default     = []
}

variable "kms_key_arn" {
  description = "Key that encrypts the flow log group."
  type        = string
}

variable "log_retention_days" {
  type    = number
  default = 365
}

variable "tags" {
  type    = map(string)
  default = {}
}
