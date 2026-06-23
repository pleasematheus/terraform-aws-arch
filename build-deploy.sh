#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Script de build & deploy do artefato no Beanstalk.
#
# Faz:
#   1. Coleta endpoints dos backends (terraform output)
#   2. Clona o repo e edita o application.properties
#   3. Builda o .war via container Maven (sem Maven local)
#   4. Sobe o .war para o S3
#   5. Cria a versão e faz deploy no Beanstalk via AWS CLI
#
# Pré-requisitos no WSL:
#   - terraform, aws cli, docker, git, python
#   - infra já provisionada (terraform apply concluído)
#   - setup-db.sh já executado (dump importado)
# ============================================================

REPO_URL="https://github.com/hkhcoder/vprofile-project.git"
REPO_BRANCH="awsrefactor"
APP_PROPS="vprofile-project/src/main/resources/application.properties"
WAR_PATH="vprofile-project/target/vprofile-v2.war"

BEAN_APP="vprofile-rearch-beanapp"
BEAN_ENV="vprofile-rearch-beanapp-env"
VERSION_LABEL="vprofile-rearch-$(date +%Y%m%d-%H%M%S)"

echo "==> [1/7] Coletando endpoints dos backends..."
RDS_ENDPOINT=$(terraform output -raw rds_endpoint)
RDS_HOST="${RDS_ENDPOINT%%:*}"

MQ_ENDPOINT=$(terraform output -raw mq_endpoint)
# Remove o prefixo amqps:// e a porta, sobra só o host
MQ_HOST=$(echo "$MQ_ENDPOINT" | sed -E 's#^amqps://##; s#:[0-9]+$##')

MC_ENDPOINT=$(terraform output -raw elasticache_endpoint)
MC_HOST="${MC_ENDPOINT%%:*}"

echo "    RDS:        $RDS_HOST"
echo "    RabbitMQ:   $MQ_HOST"
echo "    Memcached:  $MC_HOST"

echo "==> [2/7] Buscando credenciais do RDS no Secrets Manager..."
SECRET_ARN=$(terraform output -raw rds_master_secret_arn)
SECRET_JSON=$(aws secretsmanager get-secret-value \
  --secret-id "$SECRET_ARN" \
  --query 'SecretString' \
  --output text)
RDS_USER=$(echo "$SECRET_JSON" | python -c "import sys, json; print(json.load(sys.stdin)['username'])")
RDS_PASS=$(echo "$SECRET_JSON" | python -c "import sys, json; print(json.load(sys.stdin)['password'])")

echo "==> [3/7] Clonando o repositório..."
rm -rf vprofile-project
git clone -b "$REPO_BRANCH" "$REPO_URL"

echo "==> [4/7] Editando o application.properties..."
# RDS
sed -i -E "s#^jdbc.url=.*#jdbc.url=jdbc:mysql://${RDS_HOST}:3306/accounts?useUnicode=true\&characterEncoding=UTF-8\&zeroDateTimeBehavior=convertToNull#" "$APP_PROPS"
sed -i -E "s#^jdbc.username=.*#jdbc.username=${RDS_USER}#" "$APP_PROPS"
sed -i -E "s#^jdbc.password=.*#jdbc.password=${RDS_PASS}#" "$APP_PROPS"

# Memcached
sed -i -E "s#^memcached.active.host=.*#memcached.active.host=${MC_HOST}#" "$APP_PROPS"
sed -i -E "s#^memcached.active.port=.*#memcached.active.port=11211#" "$APP_PROPS"

# RabbitMQ
sed -i -E "s#^rabbitmq.address=.*#rabbitmq.address=${MQ_HOST}#" "$APP_PROPS"
sed -i -E "s#^rabbitmq.port=.*#rabbitmq.port=5671#" "$APP_PROPS"
sed -i -E "s#^rabbitmq.username=.*#rabbitmq.username=rabbit#" "$APP_PROPS"
sed -i -E "s#^rabbitmq.password=.*#rabbitmq.password=${MQ_PASSWORD}#" "$APP_PROPS"

echo "    application.properties atualizado."

echo "==> [5/7] Buildando o .war via container Maven..."
docker run --rm \
  -v "$(pwd)/vprofile-project:/app" \
  -w /app \
  maven:3.9-eclipse-temurin-17 \
  mvn install

if [[ ! -f "$WAR_PATH" ]]; then
  echo "ERRO: build falhou, $WAR_PATH não encontrado."
  exit 1
fi
echo "    Artefato gerado: $WAR_PATH"

echo "==> [6/7] Subindo o .war para o S3..."
# Pega o bucket do Beanstalk (ou cria um próprio se preferir)
BEAN_BUCKET=$(aws elasticbeanstalk create-storage-location \
  --query 'S3Bucket' --output text)
S3_KEY="${VERSION_LABEL}.war"
aws s3 cp "$WAR_PATH" "s3://${BEAN_BUCKET}/${S3_KEY}"

echo "==> [7/7] Criando versão e fazendo deploy..."
aws elasticbeanstalk create-application-version \
  --application-name "$BEAN_APP" \
  --version-label "$VERSION_LABEL" \
  --source-bundle "S3Bucket=${BEAN_BUCKET},S3Key=${S3_KEY}" \
  --auto-create-application

aws elasticbeanstalk update-environment \
  --environment-name "$BEAN_ENV" \
  --version-label "$VERSION_LABEL"

echo ""
echo "==> Deploy iniciado! Versão: $VERSION_LABEL"
echo "    Acompanhe em: AWS Console > Elastic Beanstalk > $BEAN_ENV > Events"
echo "    A aplicação leva alguns minutos para atualizar (deploy rolling)."