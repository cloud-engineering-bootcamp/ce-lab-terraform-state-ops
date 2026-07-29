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
  region = "eu-north-1"
}

resource "aws_s3_bucket" "managed" {
  bucket = "adnan-nooruddin-state-ops-managed-bucket"

  tags = {
    Name      = "Managed Bucket"
    ManagedBy = "Terraform"
  }
}

resource "aws_s3_bucket" "primary" {
  bucket = "adnan-nooruddin-state-ops-primary"

  tags = {
    Name = "primary"
  }
}

/*resource "aws_s3_bucket" "example2" {
  bucket = "adnan-nooruddin-state-ops-example2"

  tags = {
    Name = "Example 2"
  }
}*/

resource "aws_s3_bucket" "imported" {
  bucket = "adnan-nooruddin-state-ops-imported"

  tags = {
    Name      = "Imported Bucket"
    ManagedBy = "Terraform"
  }

}
