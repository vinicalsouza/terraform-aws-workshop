# Projetos Terraform para AWS — Workshop do Mauro

Três projetos Terraform completos e prontos para aplicar na AWS, feitos
para mostrar infraestrutura como código na prática.

## Os 3 projetos

| # | Projeto | O que cria | Pasta |
| - | ------- | ---------- | ----- |
| 1 | **VPC com EC2 e servidor web** | VPC, 2 subnets públicas, Internet Gateway, Security Group, EC2 t3.micro com Nginx | `vpc-ec2-webserver/` |
| 2 | **Site estático com S3 e CloudFront** | Bucket S3 privado, CloudFront com Origin Access Control, política de bucket restrita | `site-estatico-s3-cloudfront/` |
| 3 | **API serverless com Lambda e API Gateway** | Função Lambda em Python, IAM Role mínima, API HTTP com rota `GET /hello` | `serverless-lambda-api/` |

## Pré-requisitos

- **Terraform** >= 1.5.0 instalado — <https://developer.hashicorp.com/terraform/install>
- **AWS CLI** instalado e configurado com uma conta — `aws configure`
- Uma conta AWS com permissões para criar os recursos de cada projeto

## Como aplicar um projeto

Entre na pasta do projeto e rode:

```bash
cd vpc-ec2-webserver   # ou outro projeto
terraform init
terraform plan
terraform apply
```

Ao final, o Terraform mostra os outputs (IP, URL do site ou URL da API).
Para testar, use os comandos indicados no README de cada projeto.

## Como remover tudo

Sempre que terminar a demonstração, remova os recursos para não gerar custos:

```bash
terraform destroy
```

## Personalizar

Cada projeto tem variáveis no arquivo `variables.tf`:

- `aws_region` — região da AWS (padrão: `sa-east-1`, São Paulo)
- `project_name` — prefixo usado nos nomes e nas tags dos recursos
- Projeto 1 ainda tem `instance_type` (padrão: `t3.micro`)

Exemplo:

```bash
terraform apply -var="aws_region=us-east-1" -var="project_name=meu-projeto"
```

## Boas práticas aplicadas

- Nenhuma credencial fixa no código — a autenticação é feita pelo AWS CLI
- Versões dos providers fixadas (`hashicorp/aws ~> 5.0`)
- Tags em todos os recursos (`Projeto`, `Ambiente`, `Gerenciado`)
- Menor privilégio: o bucket S3 só aceita leitura do CloudFront e a
  Lambda só tem permissão para escrever logs


---

© 2026 Vinícius Almendanha de Souza / Forja Tech — Todos os Direitos Reservados. Este repositório é uma demonstração de portfólio. O produto completo — pacote organizado com os projetos, guia prático e licença de uso para projetos próprios e de clientes — é o kit "Terraform AWS na Prática", disponível nas lojas oficiais. É proibida a revenda ou redistribuição do kit.
