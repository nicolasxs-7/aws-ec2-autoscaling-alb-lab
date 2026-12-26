# Infraestrutura Elástica e de Alta Disponibilidade na AWS: EC2 Auto Scaling e Application Load Balancer

![AWS](https://img.shields.io/badge/AWS-Cloud-FF9900?logo=amazonaws&logoColor=white)
![Amazon EC2](https://img.shields.io/badge/Amazon_EC2-Auto_Scaling-ED7100?logo=amazonec2&logoColor=white)
![ELB](https://img.shields.io/badge/ALB-Load_Balancing-8C4FFF)
![AWS CLI](https://img.shields.io/badge/AWS_CLI-Automation-232F3E)
![Linux](https://img.shields.io/badge/Linux-Server-FCC624?logo=linux&logoColor=black)

Documentação técnica do laboratório prático **"Usar o Auto Scaling na AWS (Linux)"**, focado em alta disponibilidade, elasticidade horizontal Multi-AZ e balanceamento de carga com **Amazon EC2**, **AMI personalizada**, **Application Load Balancer (ALB)**, **EC2 Auto Scaling Group (ASG)**, **Amazon CloudWatch** e **AWS CLI**.

- **Duração estimada do laboratório:** ~45 minutos
- **Região de exemplo no roteiro:** `us-west-2` *(sempre utilize a Região provisionada pelo laboratório)*

> **Nota sobre as imagens:** os diagramas em `images/` são ilustrações técnicas geradas a partir do roteiro oficial do laboratório para representar a arquitetura inicial e a arquitetura final. Capturas de tela do Console da AWS podem ser adicionadas posteriormente.

---

## Objetivos

Ao concluir este laboratório, você será capaz de:

- Criar uma instância Amazon EC2 usando a **AWS CLI**.
- Criar uma imagem personalizada (**AMI**) a partir de uma instância em execução via **AWS CLI**.
- Criar um **Modelo de Execução (Launch Template)** do Amazon EC2 baseado na AMI criada.
- Configurar um **Application Load Balancer (ALB)** e um **Target Group** com health checks HTTP em `/index.php`.
- Criar e configurar um **EC2 Auto Scaling Group (ASG)** em várias Zonas de Disponibilidade (sub-redes privadas) com política **Target Tracking** de CPU em **50%**.
- Validar alta disponibilidade e elasticidade (**scale-out**) sob carga de CPU.

---

## Arquitetura da Solução

### Arquitetura Inicial (Tarefa 1 — Criação da AMI via AWS CLI)

A partir da instância **Command Host**, a AWS CLI provisiona a instância EC2 `WebServer` (`t3.micro`) executando o script `UserData.txt` (que instala um app web PHP de teste de CPU e limpa históricos/chaves). Após validar `/index.php`, uma AMI regional (`WebServerAMI`) é gerada para padronizar o Auto Scaling.

![Arquitetura Inicial — Instância WebServer e WebServerAMI](images/arquitetura-inicial.png)

### Arquitetura Final (Tarefas 2, 3 e 4 — Alta Disponibilidade Multi-AZ)

O tráfego HTTP (porta 80) chega ao **Application Load Balancer** (`WebServerELB`) nas **sub-redes públicas** de duas Zonas de Disponibilidade e é encaminhado pelo **Target Group** (`webserver-app`, health check `/index.php`) às instâncias EC2 `WebApp` gerenciadas pelo **Auto Scaling Group** nas **sub-redes privadas**. O **Amazon CloudWatch** monitora a média de CPU e aciona *scale-out* automaticamente acima de **50%**.

![Arquitetura Final — ALB, Target Group, Auto Scaling Group Multi-AZ e CloudWatch](images/arquitetura-final.png)

```text
Internet / Usuários (HTTP/80)
        │
        ▼
Application Load Balancer: WebServerELB  (Sub-redes públicas 1 e 2 | SG: HTTPAccess)
        │
        ▼
Target Group: webserver-app              (Health Check HTTP: /index.php)
        │
        ▼
EC2 Auto Scaling Group: Web App Auto Scaling Group
  ├── Launch Template: web-app-launch-template (WebServerAMI | t3.micro | SG: HTTPAccess)
  ├── Sub-rede privada 1 (10.0.2.0/24) & Sub-rede privada 2 (10.0.4.0/24)
  ├── Capacidade: Mínimo = 2 | Desejado = 2 | Máximo = 4 | Tag: Name=WebApp
  └── Política Target Tracking (CloudWatch): Média de utilização da CPU = 50%
```

---

## Resumo dos Recursos do Laboratório

| Recurso | Nome / Valor | Detalhes Principais |
|---|---|---|
| **Instância base (CLI)** | `WebServer` | `t3.micro`, `UserData.txt`, SG `HTTPAccess`, tag `Name=WebServer` |
| **AMI personalizada** | `WebServerAMI` | Criada via `aws ec2 create-image` a partir de `WebServer` |
| **Application Load Balancer** | `WebServerELB` | Sub-rede pública 1 e Sub-rede pública 2 (Multi-AZ), SG `HTTPAccess` |
| **Target Group** | `webserver-app` | Tipo: Instâncias, HTTP/80, Health Check: `/index.php` |
| **Launch Template** | `web-app-launch-template` | `WebServerAMI`, `t3.micro` *(fallback: `t2.micro`)*, SG `HTTPAccess`, sem key pair |
| **Auto Scaling Group** | `Web App Auto Scaling Group` | Sub-rede privada 1 (`10.0.2.0/24`) e privada 2 (`10.0.4.0/24`), health checks ELB ativos |
| **Capacidade / Escala** | Mín `2` / Desejado `2` / Máx `4` | Target Tracking — **Média de utilização da CPU: 50%** |
| **Tag das instâncias do ASG** | `Name=WebApp` | Permite identificar facilmente as instâncias criadas pelo grupo |

---

## Metodologia STAR

- **Situação:** Aplicações hospedadas em instâncias EC2 isoladas apresentam dois riscos críticos em produção: ponto único de falha (caso a instância fique indisponível) e degradação de desempenho sob picos repentinos de acessos.
- **Tarefa:** Projetar e implementar uma arquitetura elástica e tolerante a falhas na AWS utilizando instâncias Linux distribuídas em duas Zonas de Disponibilidade, capaz de balancear o tráfego HTTP e escalar automaticamente entre **2 e 4 instâncias** para manter a utilização média de CPU próxima a **50%**.
- **Ação:**
  1. **Provisionamento da instância base e AMI via AWS CLI:** acesso ao **Command Host** via EC2 Instance Connect, configuração da Região com `aws configure`, inspeção de `UserData.txt`, criação da instância `WebServer` (`aws ec2 run-instances`), espera até estado `running` (`aws ec2 wait instance-running`), validação de `http://PUBLIC-DNS-ADDRESS/index.php` e criação da AMI `WebServerAMI` (`aws ec2 create-image`).
  2. **Balanceamento de carga:** criação do Target Group `webserver-app` (health check `/index.php`) e do Application Load Balancer `WebServerELB` nas duas sub-redes públicas com o Security Group `HTTPAccess`.
  3. **Launch Template:** criação de `web-app-launch-template` referenciando `WebServerAMI`, `t3.micro`, Security Group `HTTPAccess` e sem par de chaves incluído no modelo.
  4. **Auto Scaling Group:** provisionamento de `Web App Auto Scaling Group` nas duas sub-redes privadas (`10.0.2.0/24` e `10.0.4.0/24`), anexado ao Target Group `webserver-app`, com health checks do ELB ativados, capacidade **2 / 2 / 4**, tag `Name=WebApp` e política Target Tracking de **50% de CPU média**.
  5. **Validação e teste de estresse:** confirmação de status `2/2` nas instâncias EC2 e `íntegro` no Target Group; acesso ao DNS do ALB no navegador e acionamento de **Iniciar stress** na aplicação PHP (elevando a CPU para ~100%) para validar o *scale-out* automático na guia **Atividade** do ASG.
- **Resultado:** Com a elevação da carga de CPU acima do alvo de **50%**, o Amazon CloudWatch detectou o aumento na métrica média do grupo e acionou a política de expansão do ASG, provisionando novas instâncias EC2 automaticamente e registrando-as no Target Group do ALB sem intervenção manual.

---

## Passo a Passo Técnico

### Tarefa 1 — Criar uma AMI para o Amazon EC2 Auto Scaling

#### 1.1 Conectar à instância Command Host
1. No Console da AWS, abra **EC2 → Instâncias**.
2. Selecione a instância **Command Host**, clique em **Conectar-se** e escolha **EC2 Instance Connect** → **Conectar-se** *(ou utilize SSH)*.

#### 1.2 Configurar a AWS CLI
Consulte a Região ativa da instância:

```bash
curl http://169.254.169.254/latest/dynamic/instance-identity/document | grep region
```

Atualize a configuração da AWS CLI:

```bash
aws configure
```

- **AWS Access Key ID:** pressione `Enter`
- **AWS Secret Access Key:** pressione `Enter`
- **Default region name:** informe a Região exibida (ex.: `us-west-2`) ou pressione `Enter`
- **Default output format:** `json`

Acesse o diretório com os arquivos auxiliares do laboratório:

```bash
cd /home/ec2-user/
more UserData.txt
```

> O `UserData.txt` atualiza os pacotes, instala o aplicativo web PHP para simulação de CPU e executa comandos de limpeza ao final para não manter histórico ou credenciais na AMI:
>
> ```bash
> find -wholename /root/.*history -wholename /home/*/.*history -exec rm -f {} \;
> find / -name 'authorized_keys' -exec rm -f {} \;
> rm -rf /var/lib/cloud/data/scripts/*
> ```

#### 1.3 Criar e validar a instância EC2 `WebServer`
No painel **Detalhes → Mostrar** do laboratório, copie os valores `KEYNAME`, `AMIID`, `HTTPACCESS` e `SUBNETID` e execute:

```bash
aws ec2 run-instances \
  --key-name KEYNAME \
  --instance-type t3.micro \
  --image-id AMIID \
  --user-data file:///home/ec2-user/UserData.txt \
  --security-group-ids HTTPACCESS \
  --subnet-id SUBNETID \
  --associate-public-ip-address \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=WebServer}]' \
  --output text \
  --query 'Instances[*].InstanceId'
```

Salve o `InstanceId` retornado como `NEW-INSTANCE-ID` e aguarde a inicialização:

```bash
aws ec2 wait instance-running --instance-ids NEW-INSTANCE-ID
```

Obtenha o DNS público da instância:

```bash
aws ec2 describe-instances \
  --instance-id NEW-INSTANCE-ID \
  --query 'Reservations[0].Instances[0].NetworkInterfaces[0].Association.PublicDnsName'
```

Copie o resultado sem aspas (`PUBLIC-DNS-ADDRESS`), aguarde ~5 minutos para o `UserData.txt` concluir e valide no navegador:

```text
http://PUBLIC-DNS-ADDRESS/index.php
```

> **Atenção:** não clique em **Iniciar stress** nesta etapa.

#### 1.4 Criar a AMI personalizada (`WebServerAMI`)

```bash
aws ec2 create-image --name WebServerAMI --instance-id NEW-INSTANCE-ID
```

> Por padrão, o comando reinicia a instância antes de capturar a AMI para garantir a integridade do sistema de arquivos. *(Caso precise evitar o reboot em outro cenário, existe a flag opcional `--no-reboot`.)*

Para acompanhar o status da imagem via CLI:

```bash
aws ec2 describe-images --owners self --filters "Name=name,Values=WebServerAMI"
```

---

### Tarefa 2 — Criar o Ambiente de Auto Scaling

#### 2.1 Criar o Target Group e o Application Load Balancer (`WebServerELB`)
1. Em **EC2 → Balanceadores de carga → Criar balanceador de carga → Application Load Balancer**.
2. **Nome:** `WebServerELB`.
3. **Mapeamento de rede:** selecione a **VPC do laboratório** e marque as duas Zonas de Disponibilidade usando **Sub-rede pública 1** e **Sub-rede pública 2**.
4. **Grupos de segurança:** remova o grupo padrão e selecione **`HTTPAccess`**.
5. Em **Listeners e roteamento**, clique em **Criar grupo de destino** (nova guia):
   - **Tipo de destino:** `Instâncias`
   - **Nome:** `webserver-app`
   - **Caminho de verificação de integridade:** `/index.php`
   - Clique em **Próximo → Criar grupo de destino**.
6. Retorne ao ALB, clique em **Atualizar** ao lado de **Encaminhar para**, selecione **`webserver-app`** e conclua em **Criar balanceador de carga**.
7. Copie o **Nome do DNS** do `WebServerELB` para usar no teste.

#### 2.2 Criar o Modelo de Execução (`web-app-launch-template`)
1. Em **EC2 → Modelos de execução → Criar modelo de execução**.
2. **Nome:** `web-app-launch-template`.
3. **Descrição da versão:** `A web server for the load test app`.
4. Marque **Fornecer orientação para me ajudar a configurar um modelo que eu possa usar com o EC2 Auto Scaling**.
5. **AMI (Minhas AMIs):** `WebServerAMI`.
6. **Tipo de instância:** `t3.micro` *(caso indisponível, use `t2.micro`)*.
7. **Par de chaves:** `Não incluir no modelo de execução`.
8. **Grupos de segurança:** `HTTPAccess`.
9. Clique em **Criar modelo de execução**.

#### 2.3 Criar o Grupo do Auto Scaling (`Web App Auto Scaling Group`)
1. Selecione `web-app-launch-template` → **Ações → Criar grupo do Auto Scaling**.
2. **Nome:** `Web App Auto Scaling Group`.
3. **Rede:** selecione a **VPC do laboratório**, **Sub-rede privada 1 (`10.0.2.0/24`)** e **Sub-rede privada 2 (`10.0.4.0/24`)**.
4. **Balanceamento de carga:** selecione **Anexar a um balanceador de carga existente** → **Grupos de destino** → `webserver-app | HTTP`.
5. **Verificações de integridade:** ative **verificações de integridade do Elastic Load Balancing**.
6. **Tamanho do grupo:**
   - **Capacidade desejada:** `2`
   - **Capacidade mínima:** `2`
   - **Capacidade máxima:** `4`
7. **Política de escalabilidade:** selecione **Política de escalabilidade de rastreamento de destino** (*Target Tracking*):
   - **Tipo de métrica:** `Média de utilização da CPU`
   - **Valor de destino:** `50`
8. **Notificações:** clique em **Próximo** (sem alterações).
9. **Tags:** adicione `Chave: Name` e `Valor: WebApp`.
10. Revise e clique em **Criar grupo do Auto Scaling**.

---

### Tarefa 3 — Verificar a Configuração

1. Em **EC2 → Instâncias**, aguarde até que as duas instâncias **`WebApp`** exibam **Aprovado em 2/2 verificações**.
2. Em **EC2 → Grupos de destino → `webserver-app` → Destinos**, confirme que as duas instâncias estão com status **íntegro** (*healthy*).

---

### Tarefa 4 — Testar o Auto Scaling (Scale-out)

1. Abra uma nova guia no navegador e acesse o **Nome do DNS** do `WebServerELB`.
2. Na página da aplicação PHP, clique em **Iniciar stress** *(dispara carga de CPU em segundo plano até ~100% na instância que atendeu à requisição)*.
3. Em **EC2 → Grupos do Auto Scaling → `Web App Auto Scaling Group` → Atividade**, aguarde alguns minutos até visualizar o evento de criação de uma nova instância EC2 acionado pelo Amazon CloudWatch.
4. Confira as novas instâncias também no painel **EC2 → Instâncias** e nos destinos do Target Group `webserver-app`.

> **Alternativas de validação via CLI / Linux (opcionais fora do app PHP):**
> - Teste de estresse manual em terminal Linux: `stress --cpu 2 --timeout 300` ou `yes > /dev/null &`
> - Inspeção do ASG via CLI: `aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "Web App Auto Scaling Group"`

---

### Encerramento do Laboratório

1. Na interface do laboratório, clique em **Encerrar laboratório** → **Sim** para remover os recursos provisionados.
2. Feche o painel quando a confirmação de encerramento for exibida.

---

## Estrutura do Repositório

```text
aws-ec2-autoscaling-alb-lab/
├── images/
│   ├── arquitetura-inicial.png      # Diagrama da Tarefa 1 (Command Host → WebServer → WebServerAMI)
│   └── arquitetura-final.png        # Diagrama Multi-AZ (ALB → Target Group → ASG + CloudWatch)
├── scripts/
│   ├── 01-configurar-cli.sh         # Checa Região (IMDS) e orienta configuração da AWS CLI
│   ├── 02-criar-ec2-e-ami.sh        # Script parametrizado para lançar WebServer e gerar WebServerAMI
│   └── 03-monitorar-asg.sh          # Consulta AMI, saúde do Target Group e atividades do ASG
└── README.md
```

### Como usar os scripts de referência

```bash
chmod +x scripts/*.sh

# Tarefa 1.2 — Conferir Região e passos de configuração
./scripts/01-configurar-cli.sh

# Tarefas 1.3 e 1.4 — Provisionar WebServer e criar WebServerAMI
export KEYNAME="seu-key-pair"
export AMIID="ami-xxxxxxxxxxxxxxxxx"
export HTTPACCESS="sg-xxxxxxxxxxxxxxxxx"
export SUBNETID="subnet-xxxxxxxxxxxxxxxxx"
./scripts/02-criar-ec2-e-ami.sh

# Tarefas 3 e 4 — Acompanhar integridade dos destinos e scale-out do ASG
./scripts/03-monitorar-asg.sh
```

---

## Competências Demonstradas

- Arquitetura de Alta Disponibilidade Multi-AZ (sub-redes públicas e privadas)
- Elasticidade Automática (`EC2 Auto Scaling Group`, `Launch Template` e política *Target Tracking*)
- Balanceamento de Carga (`Application Load Balancer` e `Target Groups` com health checks HTTP)
- Monitoramento e Gatilhos de Escala (`Amazon CloudWatch`)
- Automação e Consulta via `AWS CLI`
- Administração Linux e validação de carga de CPU

---

## Recursos Adicionais

- [Conceitos básicos do Amazon EC2 Auto Scaling](https://docs.aws.amazon.com/autoscaling/ec2/userguide/what-is-amazon-ec2-auto-scaling.html)
- [Conceitos básicos do Elastic Load Balancing](https://docs.aws.amazon.com/elasticloadbalancing/latest/userguide/what-is-load-balancing.html)

---

## Autor

**Nicolas Xavier Silva** — Estudante de Engenharia de Software | AWS Certified Cloud Practitioner
- **LinkedIn:** [linkedin.com/in/nicolasxaviers](https://www.linkedin.com/in/nicolasxaviers)
- **GitHub:** [github.com/nicolasxs-7](https://github.com/nicolasxs-7)
