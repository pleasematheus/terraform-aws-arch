resource "aws_elasticache_parameter_group" "vprofile" {
  name        = "vprofile-rearch-cache-paragrp"
  description = "vprofile-rearch-cache-paragrp"
  family      = "memcached1.6"
}

resource "aws_elasticache_subnet_group" "vprofile" {
  name        = "vprofile-rearch-cache-subgrp"
  description = "vprofile-rearch-cache-subgrp"
  subnet_ids  = data.aws_subnets.all.ids

  tags = {
    Name    = "vprofile-rearch-cache-subgrp"
    Project = var.project_name
  }
}

resource "aws_elasticache_cluster" "vprofile" {
  cluster_id           = "vprofile-rearch-cache"
  engine               = "memcached"
  engine_version       = "1.6.22"
  parameter_group_name = aws_elasticache_parameter_group.vprofile.name
  port                 = 11211
  node_type            = "cache.t2.micro"
  num_cache_nodes      = 1
  subnet_group_name    = aws_elasticache_subnet_group.vprofile.name
  security_group_ids   = [aws_security_group.backend.id]

  tags = {
    Name    = "vprofile-rearch-cache"
    Project = var.project_name
  }
}