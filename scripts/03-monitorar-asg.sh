#!/usr/bin/env bash
# ==============================================================================
# Tarefas 3 e 4: Monitorar AMI, Target Group e Auto Scaling Group via AWS CLI
# Laboratório: Usar o Auto Scaling na AWS (Linux)
#
# Variáveis opcionais:
#   ASG_NAME="Web App Auto Scaling Group"
#   TG_NAME="webserver-app"
#   AMI_NAME="WebServerAMI"
# ==============================================================================
set -euo pipefail

ASG_NAME="${ASG_NAME:-Web App Auto Scaling Group}"
TG_NAME="${TG_NAME:-webserver-app}"
AMI_NAME="${AMI_NAME:-WebServerAMI}"

echo "=== 1. Status da AMI '${AMI_NAME}' ==="
aws ec2 describe-images \
  --owners self \
  --filters "Name=name,Values=${AMI_NAME}" \
  --query 'Images[*].{ImageId:ImageId,Name:Name,State:State}' \
  --output table

echo ""
echo "=== 2. Saúde dos destinos no Target Group '${TG_NAME}' ==="
TG_ARN=$(aws elbv2 describe-target-groups \
  --names "${TG_NAME}" \
  --query 'TargetGroups[0].TargetGroupArn' \
  --output text 2>/dev/null || true)

if [[ -n "${TG_ARN}" && "${TG_ARN}" != "None" ]]; then
  aws elbv2 describe-target-health \
    --target-group-arn "${TG_ARN}" \
    --query 'TargetHealthDescriptions[*].{InstanceId:Target.Id,Port:Target.Port,State:TargetHealth.State,Reason:TargetHealth.Reason}' \
    --output table
else
  echo "Target Group '${TG_NAME}' não encontrado na Região atual."
fi

echo ""
echo "=== 3. Capacidade e instâncias do Auto Scaling Group '${ASG_NAME}' ==="
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names "${ASG_NAME}" \
  --query 'AutoScalingGroups[*].{Name:AutoScalingGroupName,Min:MinSize,Desired:DesiredCapacity,Max:MaxSize,Instances:length(Instances)}' \
  --output table

echo ""
echo "=== 4. Últimas atividades de escalonamento (scale-out/scale-in) ==="
aws autoscaling describe-scaling-activities \
  --auto-scaling-group-name "${ASG_NAME}" \
  --max-items 10 \
  --query 'Activities[*].{StartTime:StartTime,Status:StatusCode,Description:Description}' \
  --output table
