terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# 1. Virginia (US East 1)
provider "aws" {
  region = "us-east-1"
  alias  = "virginia"
}

# 2. Mumbai (Asia Pacific South 1)
provider "aws" {
  region = "ap-south-1"
  alias  = "mumbai"
}

# 3. Ireland (Europe West 1)
provider "aws" {
  region = "eu-west-1"
  alias  = "ireland"
}