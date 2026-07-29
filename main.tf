terraform {
  required_version = ">= 1.6.0"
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

resource "aws_s3_bucket" "managed" {
  bucket = "state-ops-managed-bucket-julioaldana-072026"
  
  tags = {
    Name      = "Managed Bucket"
    ManagedBy = "Terraform"
  }
}

resource "aws_s3_bucket" "primary" {
  bucket = "state-ops-example1-julioaldana-072026"
  
  tags = {
    Name = "Example 1"
  }
}

resource "aws_s3_bucket" "imported" {
  bucket = "state-ops-unmanaged-julioaldana-072026"
  
  tags = {
    Name      = "Imported Bucket"
    ManagedBy = "Terraform"
  }
}
