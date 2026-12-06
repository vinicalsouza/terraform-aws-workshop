# Projeto 3 — API serverless com Lambda e API Gateway
#
# O que este projeto cria na AWS:
#   - Uma função Lambda em Python que responde com um JSON de saudação
#   - Uma IAM Role com política mínima (só logs no CloudWatch)
#   - Uma API HTTP (API Gateway v2) com a rota GET /hello integrada à Lambda
#
# Uso:
#   terraform init
#   terraform plan
#   terraform apply
#   curl "<url-da-api>/hello?nome=Mauro"
#   terraform destroy   # para remover tudo e não gerar custos
#
# Pré-requisitos: AWS CLI configurado (aws configure) e Terraform instalado.

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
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

# --- Pacote da Lambda ---

data "archive_file" "lambda" {
  type        = "zip"
  source_file = "${path.module}/lambda_function.py"
  output_path = "${path.module}/lambda_function.zip"
}

# --- IAM Role da Lambda (política mínima: só logs) ---

resource "aws_iam_role" "lambda" {
  name = "${var.project_name}-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-lambda-role"
  }
}

resource "aws_iam_role_policy_attachment" "lambda_logs" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# --- Função Lambda ---

resource "aws_lambda_function" "hello" {
  #checkov:skip=CKV_AWS_272: Code signing exige perfil no AWS Signer e bucket versionado; fora do escopo de um workshop introdutório.
  #checkov:skip=CKV_AWS_116: A função é chamada de forma síncrona pelo API Gateway — DLQ só se aplica a invocações assíncronas; falhas voltam ao chamador.
  #checkov:skip=CKV_AWS_115: Sem limite de concorrência reservada de propósito: é uma API de demonstração de baixo volume; em produção o limite pode ser definido.
  #checkov:skip=CKV_AWS_117: A função não acessa nenhum recurso de VPC; colocá-la numa VPC só adicionaria custo e latência, sem benefício (boa prática neste caso é NÃO usar VPC).
  #checkov:skip=CKV_AWS_50: X-Ray exigiria permissão adicional na role e custo de tracing; fora do escopo da demonstração (os logs do CloudWatch já estão habilitados pela role básica).
  function_name = "${var.project_name}-hello"
  description   = "Responde com um JSON de saudação (GET /hello)"
  role          = aws_iam_role.lambda.arn
  handler       = "lambda_function.lambda_handler"
  runtime       = "python3.12"
  timeout       = 10
  memory_size   = 128

  filename         = data.archive_file.lambda.output_path
  source_code_hash = data.archive_file.lambda.output_base64sha256

  tags = {
    Name = "${var.project_name}-lambda-hello"
  }
}

# --- API Gateway HTTP API ---

resource "aws_apigatewayv2_api" "hello" {
  name          = "${var.project_name}-api"
  protocol_type = "HTTP"
  description   = "API HTTP serverless com rota GET /hello"

  tags = {
    Name = "${var.project_name}-api"
  }
}

resource "aws_apigatewayv2_integration" "lambda" {
  api_id                 = aws_apigatewayv2_api.hello.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.hello.invoke_arn
  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_route" "hello" {
  #checkov:skip=CKV_AWS_309: Rota pública intencional: a API de demonstração (GET /hello) não expõe dados sensíveis e o teste com curl precisa funcionar sem credenciais.
  api_id    = aws_apigatewayv2_api.hello.id
  route_key = "GET /hello"
  target    = "integrations/${aws_apigatewayv2_integration.lambda.id}"
}

resource "aws_apigatewayv2_stage" "default" {
  #checkov:skip=CKV_AWS_76: Access logging do API Gateway pode ser habilitado em produção; na demonstração, os logs de execução da Lambda no CloudWatch bastam.
  api_id      = aws_apigatewayv2_api.hello.id
  name        = "$default"
  auto_deploy = true

  tags = {
    Name = "${var.project_name}-stage"
  }
}

# Permissão para o API Gateway invocar a Lambda
resource "aws_lambda_permission" "api_gateway" {
  statement_id  = "PermitirApiGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.hello.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.hello.execution_arn}/*/*"
}
