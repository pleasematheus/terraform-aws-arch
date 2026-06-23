resource "aws_mq_broker" "vprofile" {
  broker_name         = "vprofile-rearch-rabbitmq"
  engine_type         = "RabbitMQ"
  engine_version      = "3.13"
  host_instance_type  = "mq.t3.micro"
  deployment_mode     = "SINGLE_INSTANCE"
  publicly_accessible = false
  security_groups     = [aws_security_group.backend.id]
  subnet_ids          = [data.aws_subnets.all.ids[0]]

  user {
    username = "rabbit"
    password = var.mq_password
  }

  tags = {
    Name    = "vprofile-rearch-rabbitmq"
    Project = var.project_name
  }
}