# Projeto 2 — Site estático com S3 e CloudFront

Hospeda um site estático na AWS da forma segura e profissional:

- **Bucket S3 privado** com os arquivos do site (`index.html` e `error.html`)
- **CloudFront** distribuindo o site globalmente via HTTPS, com cache
- **Origin Access Control (OAC)** — o bucket só aceita leitura do CloudFront,
  ninguém acessa o S3 diretamente
- **Política de bucket** restrita à distribuição CloudFront

## Pré-requisitos

- AWS CLI configurado com uma conta (`aws configure`)
- Terraform >= 1.5.0 instalado

## Como usar

```bash
terraform init
terraform plan
terraform apply
```

Ao final, o Terraform mostra a URL do site:

```
cloudfront_url = "https://d1234567890abc.cloudfront.net"
```

Abra a URL no navegador para ver o site. A primeira propagação do
CloudFront pode levar alguns minutos.

## Personalizar

| Variável       | Padrão                 | Descrição                    |
| -------------- | ---------------------- | ---------------------------- |
| `aws_region`   | `sa-east-1`            | Região da AWS                |
| `project_name` | `workshop-mauro-site`  | Prefixo dos nomes e das tags |

Para publicar outro conteúdo, edite `index.html` e `error.html` e rode
`terraform apply` novamente — os arquivos são enviados ao bucket.

## Remover tudo

```bash
terraform destroy
```
