output "rds_endpoint" {
  description = "Endpoint do RDS MySQL"
  value       = aws_db_instance.vprofile.endpoint
}

output "rds_master_secret_arn" {
  description = "ARN do secret da senha do RDS no Secrets Manager"
  value       = aws_db_instance.vprofile.master_user_secret[0].secret_arn
}

output "elasticache_endpoint" {
  description = "Endpoint do ElastiCache Memcached"
  value       = aws_elasticache_cluster.vprofile.cluster_address
}

output "mq_endpoint" {
  description = "Endpoint AMQP do Amazon MQ RabbitMQ"
  value       = aws_mq_broker.vprofile.instances[0].endpoints[0]
}

output "beanstalk_endpoint" {
  description = "URL do ambiente Beanstalk"
  value       = aws_elastic_beanstalk_environment.vprofile.cname
}

output "key_pair_name" {
  description = "Nome do Key Pair criado"
  value       = aws_key_pair.vprofile_rearch.key_name
}