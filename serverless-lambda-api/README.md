# Projeto 3 — API serverless com Lambda e API Gateway

Cria uma API sem servidor na AWS:

- **Função Lambda em Python** (`lambda_function.py`) que responde com um
  JSON de saudação
- **IAM Role com política mínima** — só permissão para escrever logs no
  CloudWatch
- **API Gateway HTTP API** com a rota `GET /hello` integrada à Lambda
  (sem servidor para gerenciar, paga só por uso)

## Pré-requisitos

- AWS CLI configurado com uma conta (`aws configure`)
- Terraform >= 1.5.0 instalado

## Como usar

```bash
terraform init
terraform plan
terraform apply
```

Ao final, o Terraform mostra a URL da API:

```
hello_url = "https://abc123.execute-api.sa-east-1.amazonaws.com/hello"
```

Teste no terminal:

```bash
curl "https://abc123.execute-api.sa-east-1.amazonaws.com/hello?nome=Mauro"
```

Resposta esperada:

```json
{
  "mensagem": "Ola, Mauro! Esta resposta veio de uma Lambda na AWS.",
  "projeto": "serverless-lambda-api",
  "tecnologia": "Terraform + AWS Lambda + API Gateway"
}
```

## Personalizar

| Variável       | Padrão                      | Descrição                   |
| -------------- | --------------------------- | --------------------------- |
| `aws_region`   | `sa-east-1`                 | Região da AWS               |
| `project_name` | `workshop-mauro-serverless` | Prefixo dos nomes e das tags |

Para mudar a lógica da API, edite `lambda_function.py` e rode
`terraform apply` novamente.

## Remover tudo

```bash
terraform destroy
```
