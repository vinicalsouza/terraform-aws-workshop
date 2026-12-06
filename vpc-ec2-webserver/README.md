# Projeto 1 — VPC com EC2 e servidor web (Nginx)

Cria uma infraestrutura completa na AWS para hospedar um site simples:

- **VPC** `10.0.0.0/16` com DNS habilitado
- **2 subnets públicas** em zonas de disponibilidade diferentes (alta disponibilidade)
- **Internet Gateway** + tabela de rotas para acesso à internet
- **Security Group** liberando HTTP (80) público e SSH (22) restrito ao IP
  definido em `ssh_allowed_cidr` (por padrão, o SSH nasce fechado para todos)
- **Instância EC2 t3.micro** com Amazon Linux 2023 e Nginx instalado
  automaticamente via `user_data`, servindo uma página HTML de exemplo

## Pré-requisitos

- AWS CLI configurado com uma conta (`aws configure`)
- Terraform >= 1.5.0 instalado

## Como usar

```bash
terraform init
terraform plan
terraform apply
```

Ao final, o Terraform mostra o IP público e a URL do site:

```
public_ip = "54.x.x.x"
url       = "http://54.x.x.x"
```

Abra a URL no navegador para ver a página servida pelo Nginx.

## Personalizar

| Variável          | Padrão                    | Descrição                               |
| ----------------- | ------------------------- | --------------------------------------- |
| `aws_region`      | `sa-east-1`               | Região da AWS                           |
| `project_name`    | `workshop-mauro-vpc-ec2`  | Prefixo dos nomes e das tags            |
| `ssh_allowed_cidr`| `203.0.113.10/32`         | CIDR autorizado ao SSH (use seu IP/32)  |
| `instance_type`   | `t3.micro`                | Tipo da instância EC2                   |

Exemplo:

```bash
terraform apply -var="aws_region=us-east-1" -var="instance_type=t2.micro"
```

## Remover tudo

```bash
terraform destroy
```
