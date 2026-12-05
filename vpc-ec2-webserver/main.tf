# Projeto 1 — VPC com EC2 e servidor web (Nginx)
#
# O que este projeto cria na AWS:
#   - Uma VPC com 2 subnets públicas em zonas de disponibilidade diferentes
#   - Internet Gateway + tabela de rotas para acesso à internet
#   - Security Group liberando HTTP (80) e SSH (22)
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
  vpc_id                  = aws_vpc.principal.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = data.aws_availability_zones.disponiveis.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-subnet-publica-a"
  }
}

resource "aws_subnet" "publica_b" {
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

resource "aws_security_group" "web" {
  name        = "${var.project_name}-sg-web"
  description = "Libera HTTP e SSH para o servidor web"
  vpc_id      = aws_vpc.principal.id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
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
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.publica_a.id
  vpc_security_group_ids = [aws_security_group.web.id]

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
