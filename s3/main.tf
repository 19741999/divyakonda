##user_policy
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "sts:AssumeRole",
      "Resource": "arn:aws:iam::967403647046:role/pat-read-nonprod"
    }
  ]
}


##iam_role_creation
/main.tf
locals {
  data_prefix = "ai_med_docs"
}

data "aws_iam_policy_document" "trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::820.........:user/svc-pat-user"]
    }
  }
}

data "aws_iam_policy_document" "access" {
  statement {
    sid     = "ListPrefixOnly"
    effect  = "Allow"
    actions = ["s3:ListBucket"]
    resources = [
      "arn:aws:s3:::${var.dev_bucket_name}",
      "arn:aws:s3:::${var.uat_bucket_name}",
    ]
    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["${local.data_prefix}/", "${local.data_prefix}/*"]
    }
  }

  statement {
    sid     = "ReadPrefixOnly"
    effect  = "Allow"
    actions = ["s3:GetObject"]
    resources = [
      "arn:aws:s3:::${var.dev_bucket_name}/${local.data_prefix}/*",
      "arn:aws:s3:::${var.uat_bucket_name}/${local.data_prefix}/*",
    ]
  }

  statement {
    sid       = "DecryptWithBucketKey"
    effect    = "Allow"
    actions   = ["kms:Decrypt"]
    resources = ["arn:aws:kms:ca-central-1:960......:key/${var.kms_key_id}"]
  }
}

resource "aws_iam_role" "role" {
  name               = var.role_name
  assume_role_policy = data.aws_iam_policy_document.trust.json

  tags = {
    Purpose = "temporary-migration-access"
  }
}

resource "aws_iam_policy" "policy" {
  name   = var.policy_name
  policy = data.aws_iam_policy_document.access.json
}

resource "aws_iam_role_policy_attachment" "policy_attachment" {
  role       = aws_iam_role.role.name
  policy_arn = aws_iam_policy.policy.arn
}

output "role_arn" {
  value = aws_iam_role.role.arn
}





