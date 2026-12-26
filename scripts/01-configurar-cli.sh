#!/usr/bin/env bash
# ==============================================================================
# Tarefa 1.2: Verificar a Região do Command Host e configurar a AWS CLI
# Laboratório: Usar o Auto Scaling na AWS (Linux)
# ==============================================================================
set -euo pipefail

echo "=== 1. Consultando a Região da instância Command Host via IMDS ==="
# Nota: usa IMDSv1 conforme o roteiro original do laboratório.
# Em ambientes com IMDSv2 obrigatório, obtenha antes um token com PUT /latest/api/token.
curl -s http://169.254.169.254/latest/dynamic/instance-identity/document | grep region || {
  echo "Aviso: não foi possível consultar o endpoint IMDS (execute este script na instância EC2 Command Host)."
}

echo ""
echo "=== 2. Configure a AWS CLI (pressione Enter nas chaves, informe a Região e saída 'json') ==="
echo "Comando:"
echo "  aws configure"
echo ""
echo "Exemplo de respostas:"
echo "  AWS Access Key ID:     <Enter>"
echo "  AWS Secret Access Key: <Enter>"
echo "  Default region name:   us-west-2 (ou a Região retornada acima)"
echo "  Default output format: json"
echo ""
echo "=== 3. Acesse o diretório dos scripts do laboratório ==="
echo "  cd /home/ec2-user/"
echo "  more UserData.txt"
