provider "aws" {
  region = "us-east-1"
}

# 1. Random ID for Unique S3 Naming
resource "random_id" "id" {
  byte_length = 4
}

# 2. Budget Resource ($10 Cap, 80% Alert)
resource "aws_budgets_budget" "tlab_budget" {
  name              = "titan-fintech-monthly-budget"
  budget_type       = "COST"
  limit_amount      = "10.0"
  limit_unit        = "USD"
  time_unit         = "MONTHLY"
  time_period_start = "2026-01-01_00:00"

  notification {
    comparison_operator        = "GREATER_THAN"
    notification_type          = "ACTUAL"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    subscriber_email_addresses = ["khantodennis@gmail.com"]
  }
}

# 3. Dynamic Private S3 Vault Bucket
resource "aws_s3_bucket" "titan_vault" {
  bucket = "titan-fintech-vault-dk-${random_id.id.hex}"
}

resource "aws_s3_bucket_public_access_block" "titan_vault_privacy" {
  bucket                  = aws_s3_bucket.titan_vault.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# 4. IAM Role & Least Privilege Policy (S3 PutObject Only)
resource "aws_iam_role" "titan_ec2_role" {
  name = "Titan-EC2-Vault-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_policy" "s3_put_only" {
  name        = "Titan-S3-PutOnly-Policy"
  description = "Allows only s3:PutObject action on the Titan vault bucket"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.titan_vault.arn}/*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "titan_attach" {
  role       = aws_iam_role.titan_ec2_role.name
  policy_arn = aws_iam_policy.s3_put_only.arn
}

# 5. IAM Instance Profile & Ubuntu EC2 Instance
resource "aws_iam_instance_profile" "titan_profile" {
  name = "Titan-EC2-Vault-Instance-Profile"
  role = aws_iam_role.titan_ec2_role.name
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_instance" "titan_ec2" {
  ami                  = data.aws_ami.ubuntu.id
  instance_type        = "t2.micro"
  iam_instance_profile = aws_iam_instance_profile.titan_profile.name

  tags = {
    Name = "Titan-Vault-Server"
  }
}
