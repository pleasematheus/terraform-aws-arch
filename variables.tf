variable "aws_region" {
  description = "Região AWS onde os recursos serão criados"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Nome do projeto, usado como prefixo nos recursos"
  type        = string
  default     = "vprofile"
}

variable "my_ip" {
  description = "Seu IP público com /32 para acesso SSH"
  type        = string
}

variable "mq_password" {
  description = "Senha do usuário RabbitMQ no Amazon MQ"
  type        = string
  sensitive   = true
}

variable "rds_public" {
  description = "Se true, expõe o RDS publicamente (use apenas durante o import do dump)"
  type        = bool
  default     = false
}