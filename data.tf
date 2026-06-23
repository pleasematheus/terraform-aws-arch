data "aws_caller_identity" "current" {}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "all" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name   = "availabilityZone"
    values = ["us-east-1a", "us-east-1b", "us-east-1c", "us-east-1d", "us-east-1e", "us-east-1f"]
  }
}

data "aws_security_group" "beanstalk_elb" {
  filter {
    name   = "tag:elasticbeanstalk:environment-name"
    values = [aws_elastic_beanstalk_environment.vprofile.name]
  }

  filter {
    name   = "group-name"
    values = ["awseb*"]
  }
}