resource "aws_db_parameter_group" "vprofile" {
  name        = "vprofile-rds-rearch-paragrp"
  description = "vprofile-rds-rearch-paragrp"
  family      = "mysql8.0"
}

resource "aws_db_subnet_group" "vprofile" {
  name        = "vprofile-rds-rearch-subgrp"
  description = "vprofile-rds-rearch-subgrp"
  subnet_ids  = data.aws_subnets.all.ids

  tags = {
    Name    = "vprofile-rds-rearch-subgrp"
    Project = var.project_name
  }
}

resource "aws_db_instance" "vprofile" {
  identifier        = "vprofile-rds-rearch"
  engine            = "mysql"
  engine_version    = "8.0.39"
  instance_class    = "db.t4g.micro"
  allocated_storage = 20
  storage_type      = "gp3"

  db_name                     = "accounts"
  username                    = "admin"
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.vprofile.name
  parameter_group_name   = aws_db_parameter_group.vprofile.name
  vpc_security_group_ids = [aws_security_group.backend.id]

  publicly_accessible     = var.rds_public
  skip_final_snapshot     = true
  backup_retention_period = 0

  tags = {
    Name    = "vprofile-rds-rearch"
    Project = var.project_name
  }
}