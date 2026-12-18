terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 7.0"
    }
  }
}

data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

locals {
  foundation_model_arns = [
    for id in var.model_ids : "arn:aws:bedrock:*::foundation-model/${id}"
  ]
  inference_profile_arns = [
    for id in var.inference_profile_ids :
    "arn:aws:bedrock:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:inference-profile/${id}"
  ]
}

# The policy a workload attaches to its task role: invoke exactly these models, nothing else.
# Cross-region inference profiles fan out to foundation models in several regions, hence "*".
data "aws_iam_policy_document" "invoke" {
  statement {
    sid = "InvokeApprovedModelsOnly"
    actions = [
      "bedrock:InvokeModel",
      "bedrock:InvokeModelWithResponseStream",
    ]
    resources = concat(local.foundation_model_arns, local.inference_profile_arns)
  }
}

resource "aws_iam_policy" "invoke" {
  name        = "${var.name}-bedrock-invoke"
  description = "Invoke only the Bedrock models approved for ${var.name}"
  policy      = data.aws_iam_policy_document.invoke.json
  tags        = var.tags
}

# ---- Invocation logging: what was asked of the models, kept encrypted ----------------------

resource "aws_cloudwatch_log_group" "invocations" {
  count             = var.enable_invocation_logging ? 1 : 0
  name              = "/${var.name}/bedrock-invocations"
  retention_in_days = var.log_retention_days
  kms_key_id        = var.kms_key_arn
  tags              = var.tags
}

data "aws_iam_policy_document" "logging_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["bedrock.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

data "aws_iam_policy_document" "logging_write" {
  count = var.enable_invocation_logging ? 1 : 0
  statement {
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.invocations[0].arn}:log-stream:*"]
  }
}

resource "aws_iam_role" "logging" {
  count              = var.enable_invocation_logging ? 1 : 0
  name               = "${var.name}-bedrock-logging"
  assume_role_policy = data.aws_iam_policy_document.logging_assume.json
  tags               = var.tags
}

resource "aws_iam_role_policy" "logging" {
  count  = var.enable_invocation_logging ? 1 : 0
  name   = "write-invocation-logs"
  role   = aws_iam_role.logging[0].id
  policy = data.aws_iam_policy_document.logging_write[0].json
}

# One per account and region: set enable_invocation_logging = false if another stack owns it.
resource "aws_bedrock_model_invocation_logging_configuration" "this" {
  count = var.enable_invocation_logging ? 1 : 0
  logging_config {
    embedding_data_delivery_enabled = false
    image_data_delivery_enabled     = false
    text_data_delivery_enabled      = true
    cloudwatch_config {
      log_group_name = aws_cloudwatch_log_group.invocations[0].name
      role_arn       = aws_iam_role.logging[0].arn
    }
  }
  depends_on = [aws_iam_role_policy.logging]
}
