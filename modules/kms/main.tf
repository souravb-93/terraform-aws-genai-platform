terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 7.0"
    }
  }
}

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# One customer-managed key for the platform's data: RDS, its secret, logs, ECR images.
# Administration stays with the account (IAM policies decide who may use the key); the
# CloudWatch Logs service is allowed to use it only for log groups in this account and region.
#
# In a KMS *key policy* the resource "*" means "this key", so the IAM-policy wildcard checks do not
# apply: a key policy cannot name another resource.
data "aws_iam_policy_document" "key" {
  #checkov:skip=CKV_AWS_356:resource "*" in a key policy refers to the key itself
  #checkov:skip=CKV_AWS_111:account administration of the key is the AWS-documented default statement
  #checkov:skip=CKV_AWS_109:account administration of the key is the AWS-documented default statement
  statement {
    sid       = "AccountAdministration"
    actions   = ["kms:*"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
  }

  statement {
    sid = "CloudWatchLogs"
    actions = [
      "kms:Encrypt*",
      "kms:Decrypt*",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:Describe*",
    ]
    resources = ["*"]
    principals {
      type        = "Service"
      identifiers = ["logs.${data.aws_region.current.region}.amazonaws.com"]
    }
    condition {
      test     = "ArnLike"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:aws:logs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:log-group:*"]
    }
  }
}

resource "aws_kms_key" "this" {
  description             = "${var.name} data encryption key"
  enable_key_rotation     = true
  deletion_window_in_days = var.deletion_window_in_days
  policy                  = data.aws_iam_policy_document.key.json
  tags                    = var.tags
}

resource "aws_kms_alias" "this" {
  name          = "alias/${var.name}"
  target_key_id = aws_kms_key.this.key_id
}
