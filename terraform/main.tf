terraform {
  required_version = ">= 1.3.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

locals {
  name = "lab06-sovereignty-dr"
}

# --- Data Sources ---
# Assume we are deploying this into the Lab-04 Cisco Backbone VPC
data "aws_vpc" "lab" {
  filter {
    name   = "tag:Name"
    values = ["lab04-cisco-backbone-vpc"]
  }
}

data "aws_subnets" "public" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.lab.id]
  }
  filter {
    name   = "tag:Name"
    values = ["*public*"]
  }
}

# --- AWS S3 Bucket for Disaster Recovery ---
resource "aws_s3_bucket" "dr_backup" {
  bucket_prefix = "${local.name}-backup-"
  force_destroy = true
}

resource "aws_s3_bucket_versioning" "dr_backup" {
  bucket = aws_s3_bucket.dr_backup.id
  versioning_configuration {
    status = "Enabled"
  }
}

# --- AWS Storage Gateway (NFS File Gateway) ---

# Note: Deploying a full Storage Gateway Appliance via strictly Terraform is complex 
# because it requires activation via a web browser or API call to an IP address that 
# is reachable from the provisioning machine.
# For the scope of this architecture lab, we provision the surrounding IAM and 
# document the Gateway requirements, or simulate the NFS endpoint.

resource "aws_iam_role" "gateway_role" {
  name = "${local.name}-gateway-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "storagegateway.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "gateway_s3_access" {
  name = "${local.name}-s3-access"
  role = aws_iam_role.gateway_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "s3:GetAccelerateConfiguration",
          "s3:GetBucketLocation",
          "s3:GetBucketVersioning",
          "s3:ListBucket",
          "s3:ListBucketVersions",
          "s3:ListBucketMultipartUploads"
        ]
        Effect   = "Allow"
        Resource = aws_s3_bucket.dr_backup.arn
      },
      {
        Action = [
          "s3:AbortMultipartUpload",
          "s3:DeleteObject",
          "s3:DeleteObjectVersion",
          "s3:GetObject",
          "s3:GetObjectAcl",
          "s3:GetObjectVersion",
          "s3:ListMultipartUploadParts",
          "s3:PutObject",
          "s3:PutObjectAcl"
        ]
        Effect   = "Allow"
        Resource = "${aws_s3_bucket.dr_backup.arn}/*"
      }
    ]
  })
}

# Simulate the Gateway provision for documentation
# In practice, you launch an EC2 instance with the Storage Gateway AMI, activate it, 
# and then create the aws_storagegateway_nfs_file_share resource pointing to this IAM role and S3 Bucket.

output "s3_dr_bucket_name" {
  value = aws_s3_bucket.dr_backup.id
}
