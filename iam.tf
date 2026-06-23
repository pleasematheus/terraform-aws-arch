resource "aws_iam_role" "beanstalk" {
  name        = "vprofile-rearch-beanrole"
  description = "Allows EC2 instances to call AWS services on your behalf"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { Service = "ec2.amazonaws.com" }
        Action    = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name    = "vprofile-rearch-beanrole"
    Project = var.project_name
  }
}

resource "aws_iam_role_policy_attachment" "beanstalk_admin" {
  role       = aws_iam_role.beanstalk.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess-AWSElasticBeanstalk"
}

resource "aws_iam_role_policy_attachment" "beanstalk_custom_platform" {
  role       = aws_iam_role.beanstalk.name
  policy_arn = "arn:aws:iam::aws:policy/AWSElasticBeanstalkCustomPlatformforEC2Role"
}

resource "aws_iam_role_policy_attachment" "beanstalk_sns" {
  role       = aws_iam_role.beanstalk.name
  policy_arn = "arn:aws:iam::aws:policy/AWSElasticBeanstalkRoleSNS"
}

resource "aws_iam_role_policy_attachment" "beanstalk_webtier" {
  role       = aws_iam_role.beanstalk.name
  policy_arn = "arn:aws:iam::aws:policy/AWSElasticBeanstalkWebTier"
}

resource "aws_iam_instance_profile" "beanstalk" {
  name = "vprofile-rearch-beanrole"
  role = aws_iam_role.beanstalk.name
}