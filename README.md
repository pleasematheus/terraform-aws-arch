# vProfile — Re-arquitetura com AWS Managed Services

Provisionamento via Terraform de uma aplicação Java multi-tier usando serviços gerenciados da AWS, em contraste com a abordagem lift-and-shift (backends self-managed em EC2).

## Arquitetura

A aplicação Tomcat consome três backends, todos como serviços gerenciados:

| Componente | Lift-and-shift | Re-arquitetura (este projeto) |
|---|---|---|
| Banco de dados | MySQL em EC2 | Amazon RDS (MySQL 8.0) |
| Cache | Memcached em EC2 | Amazon ElastiCache |
| Fila de mensagens | RabbitMQ em EC2 | Amazon MQ |
| Aplicação web | EC2 + ASG manual | Elastic Beanstalk (Tomcat) |

O Beanstalk orquestra EC2, Application Load Balancer e Auto Scaling Group automaticamente.

## Pré-requisitos

Todos no ambiente onde os scripts serão executados (ex: WSL):

- Terraform >= 1.13.4
- AWS CLI (autenticado via `aws configure`)
- Docker
- git
- python (para parsing de JSON do Secrets Manager)

> Recomenda-se manter o projeto no filesystem nativo do Linux/WSL (`~/...`), não em `/mnt/c/`, para evitar problemas de montagem de volume no Docker e melhor performance de I/O.

## Estrutura de arquivos

```
rearch/
├── provider.tf          # Providers AWS, TLS e Local
├── variables.tf         # Variáveis do projeto
├── terraform.tfvars     # Valores das variáveis (NÃO commitar)
├── data.tf              # Data sources (VPC, subnets, SG do Beanstalk)
├── main.tf              # Key pair e Security Groups
├── rds.tf               # RDS MySQL
├── elasticache.tf       # ElastiCache Memcached
├── mq.tf                # Amazon MQ RabbitMQ
├── iam.tf               # IAM role e instance profile do Beanstalk
├── beanstalk.tf         # Application e Environment Beanstalk
├── outputs.tf           # Endpoints e informações dos recursos
├── setup-db.sh          # Importa o dump no RDS
└── build-deploy.sh      # Builda e faz deploy do artefato
```

## Ordem de execução

A re-arquitetura não é um único `terraform apply` por causa de etapas intermediárias que dependem de recursos já provisionados.

### 1. Provisionar a infraestrutura

```bash
terraform init
terraform apply
```

Cria todos os recursos. O RDS leva vários minutos.

### 2. Importar o dump no banco

```bash
chmod +x setup-db.sh
./setup-db.sh
```

Este script:
- Reaplica a infra com `rds_public=true` (expõe o RDS temporariamente)
- Busca a senha do RDS no Secrets Manager
- Clona o repositório e importa `db_backup.sql` via container `mysql:8.0`
- Reaplica com `rds_public=false` (fecha o acesso público)

### 3. Build e deploy do artefato

```bash
chmod +x build-deploy.sh
export MQ_PASSWORD="<senha-do-rabbitmq>"
./build-deploy.sh
```

Este script:
- Coleta os endpoints dos backends via `terraform output`
- Edita o `application.properties` com os endpoints reais
- Builda o `.war` via container Maven (sem Maven local)
- Sobe o artefato para o S3 e faz deploy no Beanstalk via AWS CLI

## Pontos de atenção

**`application.properties`** — o `build-deploy.sh` usa `sed` assumindo nomes de chave específicos (`jdbc.url`, `memcached.active.host`, `rabbitmq.address`, etc.). Confirme os nomes reais no branch `awsrefactor` antes de rodar; se não casarem, o `sed` falha silenciosamente e a aplicação sobe sem conseguir conectar nos backends.

**Porta do RabbitMQ** — o Amazon MQ usa AMQPS (TLS) na porta **5671**, diferente da 5672 do RabbitMQ self-managed. O script já trata isso.

**Service role do Beanstalk** — a `aws-elasticbeanstalk-service-role` é criada automaticamente no primeiro uso do Beanstalk na conta. Se for sua primeira vez, ela pode não existir ainda e o `apply` do environment falha.

**RDS público temporário** — o `setup-db.sh` faz dois `terraform apply` completos para alternar o `rds_public`. É um trade-off conhecido: acopla o ciclo do banco ao da infra em troca de simplicidade.

## Custos

RDS, ElastiCache e Amazon MQ geram **custo contínuo** mesmo ociosos. O Amazon MQ em particular **não está no free tier**. Ao terminar:

```bash
terraform destroy
```

## Fora de escopo

Por não envolver um domínio registrado, foram omitidos:

- Listener HTTPS com certificado ACM
- Distribuição CloudFront

Ambos dependem de um domínio próprio + certificado para terem propósito funcional.