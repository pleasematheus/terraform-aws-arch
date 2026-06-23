#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Script orquestrador: provisiona a infra, importa o dump
# do banco no RDS e fecha o acesso público novamente.
#
# Pré-requisitos:
#   - terraform, aws cli e docker instalados
#   - terraform.tfvars preenchido
#   - AWS CLI autenticado (aws configure)
# ============================================================

REPO_URL="https://github.com/hkhcoder/vprofile-project.git"
REPO_BRANCH="awsrefactor"
DB_NAME="accounts"
DUMP_PATH="vprofile-project/src/main/resources/db_backup.sql"

echo "==> [1/6] Aplicando infra com RDS público temporário..."
terraform apply -auto-approve -var="rds_public=true"

echo "==> [2/6] Coletando endpoint do RDS..."
RDS_ENDPOINT=$(terraform output -raw rds_endpoint)
# Remove a porta (:3306) caso venha junto no endpoint
RDS_HOST="${RDS_ENDPOINT%%:*}"
echo "    Endpoint: $RDS_HOST"

echo "==> [3/6] Buscando senha do RDS no Secrets Manager..."
SECRET_ARN=$(terraform output -raw rds_master_secret_arn)
SECRET_JSON=$(aws secretsmanager get-secret-value \
  --secret-id "$SECRET_ARN" \
  --query 'SecretString' \
  --output text)
DB_USER=$(echo "$SECRET_JSON" | python -c "import sys, json; print(json.load(sys.stdin)['username'])")
DB_PASS=$(echo "$SECRET_JSON" | python -c "import sys, json; print(json.load(sys.stdin)['password'])")

echo "==> [4/6] Clonando o repositório do projeto..."
rm -rf vprofile-project
git clone -b "$REPO_BRANCH" "$REPO_URL"

echo "==> [5/6] Importando o dump no RDS via Docker..."
docker run --rm \
  -v "$(pwd)/$DUMP_PATH:/tmp/db_backup.sql:ro" \
  mysql:8.0 \
  sh -c "mysql -h $RDS_HOST -u $DB_USER -p'$DB_PASS' $DB_NAME < /tmp/db_backup.sql"

echo "==> [6/6] Fechando acesso público do RDS..."
terraform apply -auto-approve -var="rds_public=false"

echo ""
echo "==> Concluído! Banco importado e RDS privado novamente."