# Projeto 1 — VPC com EC2 e servidor web (Nginx)
#
# O que este projeto cria na AWS:
#   - Uma VPC com 2 subnets públicas em zonas de disponibilidade diferentes
#   - Internet Gateway + tabela de rotas para acesso à internet
#   - Security Group liberando HTTP (80) público e SSH (22) restrito
#     ao IP definido na variável ssh_allowed_cidr
#   - Uma instância EC2 t3.micro com Amazon Linux, Nginx instalado via user_data
#     e uma página HTML simples de exemplo
#
# Pré-requisitos: AWS CLI configurado (aws configure) e Terraform instalado.
# Uso:
#   terraform init
#   terraform plan
#   terraform apply
#   terraform destroy   # para remover tudo e não gerar custos

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Projeto    = var.project_name
      Ambiente   = "workshop"
      Gerenciado = "Terraform"
    }
  }
}

# Zonas de disponibilidade da região (usamos as 2 primeiras)
data "aws_availability_zones" "disponiveis" {
  #checkov:skip=CKV_AWS_394: Projeto didático: usar as 2 primeiras AZs padrão da região é intencional e suficiente para a demonstração.
  state = "available"
}

# Imagem Amazon Linux 2023 mais recente (x86_64)
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}

# --- Rede ---

resource "aws_vpc" "principal" {
  #checkov:skip=CKV2_AWS_11: VPC Flow Logs fora do escopo deste workshop introdutório (geram custo de CloudWatch); recomendados em produção.
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

resource "aws_internet_gateway" "principal" {
  vpc_id = aws_vpc.principal.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

resource "aws_subnet" "publica_a" {
  #checkov:skip=CKV_AWS_130: Subnet pública intencional: o servidor web da demonstração precisa de IP público para ser acessado.
  vpc_id                  = aws_vpc.principal.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = data.aws_availability_zones.disponiveis.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-subnet-publica-a"
  }
}

resource "aws_subnet" "publica_b" {
  #checkov:skip=CKV_AWS_130: Subnet pública intencional: o servidor web da demonstração precisa de IP público para ser acessado.
  vpc_id                  = aws_vpc.principal.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = data.aws_availability_zones.disponiveis.names[1]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-subnet-publica-b"
  }
}

resource "aws_route_table" "publica" {
  vpc_id = aws_vpc.principal.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.principal.id
  }

  tags = {
    Name = "${var.project_name}-rt-publica"
  }
}

resource "aws_route_table_association" "publica_a" {
  subnet_id      = aws_subnet.publica_a.id
  route_table_id = aws_route_table.publica.id
}

resource "aws_route_table_association" "publica_b" {
  subnet_id      = aws_subnet.publica_b.id
  route_table_id = aws_route_table.publica.id
}

# --- Segurança ---

# Security Group padrão da VPC sem nenhuma regra (nega todo o tráfego)
resource "aws_default_security_group" "padrao" {
  vpc_id = aws_vpc.principal.id

  tags = {
    Name = "${var.project_name}-sg-padrao-bloqueado"
  }
}

resource "aws_security_group" "web" {
  #checkov:skip=CKV_AWS_260: HTTP (80) aberto ao público é o objetivo do projeto: um servidor web de demonstração acessível pela internet.
  #checkov:skip=CKV_AWS_382: Egress liberado para a instância conseguir atualizar pacotes e instalar o Nginx (user_data) na demonstração.
  name        = "${var.project_name}-sg-web"
  description = "Libera HTTP publico e SSH restrito ao IP do operador"
  vpc_id      = aws_vpc.principal.id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH restrito ao IP definido em ssh_allowed_cidr"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }

  egress {
    description = "Saida liberada"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-sg-web"
  }
}

# --- Servidor EC2 ---

resource "aws_instance" "web" {
  #checkov:skip=CKV_AWS_126: Monitoramento detalhado (1 min) gera custo extra; o monitoramento básico (5 min) basta para o workshop.
  #checkov:skip=CKV2_AWS_41: A instância não chama APIs da AWS, então nenhuma IAM Role é anexada — ausência de role é o menor privilégio neste caso.
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.publica_a.id
  vpc_security_group_ids = [aws_security_group.web.id]
  ebs_optimized          = true

  # Exige IMDSv2 (proteção contra SSRF nas credenciais temporárias)
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  # Volume raiz criptografado
  root_block_device {
    encrypted = true
  }

  user_data = <<-EOF
    #!/bin/bash
    dnf update -y
    dnf install -y nginx
    systemctl start nginx
    systemctl enable nginx
    cat > /usr/share/nginx/html/index.html <<'HTML'
    <!DOCTYPE html>
    <html lang="pt-BR">
    <head><meta charset="utf-8"><title>${var.project_name}</title></head>
    <body>
      <h1>Ola, Mauro! Servidor no ar com Terraform na AWS.</h1>
      <p>Instancia EC2 com Nginx provisionada por codigo.</p>
    </body>
    </html>
    HTML
  EOF

  tags = {
    Name = "${var.project_name}-ec2-web"
  }
}
