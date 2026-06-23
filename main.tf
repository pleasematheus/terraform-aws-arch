# Gera o par de chaves RSA
resource "tls_private_key" "vprofile_rearch" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Registra a chave pública na AWS
resource "aws_key_pair" "vprofile_rearch" {
  key_name   = "vprofile-rearch-key"
  public_key = tls_private_key.vprofile_rearch.public_key_openssh
}

# Salva a chave privada localmente como .pem
resource "local_file" "vprofile_rearch_pem" {
  content         = tls_private_key.vprofile_rearch.private_key_pem
  filename        = "${path.module}/vprofile-rearch-key.pem"
  file_permission = "0400"
}

resource "aws_security_group" "backend" {
  name        = "vprofile-rearch-backend-sg"
  description = "vprofile-rearch-backend-sg"

  ingress {
    description = "All traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "vprofile-rearch-backend-sg"
    Project = var.project_name
  }
}

resource "aws_security_group_rule" "backend_mysql_temp" {
  count             = var.rds_public ? 1 : 0
  type              = "ingress"
  description       = "MySQL temp access from my IP"
  from_port         = 3306
  to_port           = 3306
  protocol          = "tcp"
  cidr_blocks       = [var.my_ip]
  security_group_id = aws_security_group.backend.id
}

resource "aws_security_group_rule" "backend_from_beanstalk" {
  type                     = "ingress"
  description              = "All traffic from Beanstalk SG"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  security_group_id        = aws_security_group.backend.id
  source_security_group_id = data.aws_security_group.beanstalk_elb.id
}

resource "aws_security_group_rule" "backend_self" {
  type                     = "ingress"
  description              = "All traffic from backend-sg itself"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  security_group_id        = aws_security_group.backend.id
  source_security_group_id = aws_security_group.backend.id
}