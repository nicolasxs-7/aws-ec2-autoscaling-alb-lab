#!/usr/bin/env bash
# ==============================================================================
# Tarefas 1.3 e 1.4: Criar instância EC2 WebServer e gerar AMI personalizada
# Laboratório: Usar o Auto Scaling na AWS (Linux)
#
# Uso:
#   export KEYNAME="seu-key-pair"
#   export AMIID="ami-xxxxxxxxxxxxxxxxx"
#   export HTTPACCESS="sg-xxxxxxxxxxxxxxxxx"
#   export SUBNETID="subnet-xxxxxxxxxxxxxxxxx"
#   ./scripts/02-criar-ec2-e-ami.sh
#
# Variáveis opcionais:
#   INSTANCE_TYPE="t3.micro"          (fallback do lab: t2.micro)
#   USER_DATA_FILE="/home/ec2-user/UserData.txt"
#   AMI_NAME="WebServerAMI"
#   NO_REBOOT="false"                 (true adiciona --no-reboot ao create-image)
# ==============================================================================
set -euo pipefail

: "${KEYNAME:?Defina KEYNAME (ex.: export KEYNAME=\"vockey\")}"
: "${AMIID:?Defina AMIID (ex.: export AMIID=\"ami-0123456789abcdef0\")}"
: "${HTTPACCESS:?Defina HTTPACCESS (Security Group ID com acesso HTTP/80)}"
: "${SUBNETID:?Defina SUBNETID (Sub-rede pública do laboratório)}"

INSTANCE_TYPE="${INSTANCE_TYPE:-t3.micro}"
USER_DATA_FILE="${USER_DATA_FILE:-/home/ec2-user/UserData.txt}"
AMI_NAME="${AMI_NAME:-WebServerAMI}"
NO_REBOOT="${NO_REBOOT:-false}"

if [[ ! -f "${USER_DATA_FILE}" ]]; then
  echo "Erro: arquivo UserData não encontrado em ${USER_DATA_FILE}." >&2
  exit 1
fi

echo "=== 1. Lançando instância EC2 WebServer (${INSTANCE_TYPE}) ==="
NEW_INSTANCE_ID=$(aws ec2 run-instances \
  --key-name "${KEYNAME}" \
  --instance-type "${INSTANCE_TYPE}" \
  --image-id "${AMIID}" \
  --user-data "file://${USER_DATA_FILE}" \
  --security-group-ids "${HTTPACCESS}" \
  --subnet-id "${SUBNETID}" \
  --associate-public-ip-address \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=WebServer}]' \
  --output text \
  --query 'Instances[*].InstanceId')

echo "InstanceId criado: ${NEW_INSTANCE_ID}"

echo "=== 2. Aguardando a instância entrar em estado 'running' ==="
aws ec2 wait instance-running --instance-ids "${NEW_INSTANCE_ID}"

echo "=== 3. Obtendo o DNS público para validação do servidor web ==="
PUBLIC_DNS_ADDRESS=$(aws ec2 describe-instances \
  --instance-ids "${NEW_INSTANCE_ID}" \
  --output text \
  --query 'Reservations[0].Instances[0].NetworkInterfaces[0].Association.PublicDnsName')

echo "URL de validação (aguarde ~5 minutos para o UserData concluir):"
echo "  http://${PUBLIC_DNS_ADDRESS}/index.php"
echo "Importante: não clique em 'Iniciar stress' nesta etapa."
echo ""
read -r -p "Após validar /index.php, pressione Enter para criar a AMI '${AMI_NAME}' (ou Ctrl+C para sair)... "

echo "=== 4. Criando a AMI personalizada '${AMI_NAME}' ==="
CREATE_IMAGE_ARGS=(
  --name "${AMI_NAME}"
  --instance-id "${NEW_INSTANCE_ID}"
  --description "AMI personalizada para EC2 Auto Scaling Group"
)

# Por padrão, aws ec2 create-image reinicia a instância para garantir integridade do filesystem.
if [[ "${NO_REBOOT}" == "true" ]]; then
  CREATE_IMAGE_ARGS+=(--no-reboot)
fi

NEW_AMI_ID=$(aws ec2 create-image "${CREATE_IMAGE_ARGS[@]}" --output text --query 'ImageId')
echo "AMI em criação: ${NEW_AMI_ID}"

echo "=== 5. Consultando o status da AMI ==="
aws ec2 describe-images --image-ids "${NEW_AMI_ID}" \
  --query 'Images[*].{ImageId:ImageId,Name:Name,State:State}' \
  --output table

echo ""
echo "Enquanto a AMI muda para 'available', prossiga para a Tarefa 2 (ALB, Launch Template e ASG)."
