# Projeto 2 — Site estático com S3 e CloudFront
#
# O que este projeto cria na AWS:
#   - Um bucket S3 PRIVADO com os arquivos do site (index.html e error.html)
#   - Uma distribuição CloudFront com Origin Access Control (OAC),
#     para que o bucket só seja acessado pelo CloudFront
#   - Política de bucket permitindo leitura apenas ao CloudFront
#
# O site fica disponível pela URL do CloudFront (HTTPS, com cache global).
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

# --- Bucket S3 (privado) ---

resource "aws_s3_bucket" "site" {
  #checkov:skip=CKV_AWS_145: Criptografia padrão SSE-S3 (AES-256) é suficiente para um site estático público; SSE-KMS exigiria política de chave para o CloudFront e custo extra, fora do escopo do workshop.
  #checkov:skip=CKV_AWS_18: Access logging do S3 exigiria um segundo bucket de logs; fora do escopo desta demonstração introdutória.
  #checkov:skip=CKV_AWS_144: Replicação cross-region é recurso de produção/DR, fora do escopo e do orçamento de um workshop.
  #checkov:skip=CKV2_AWS_62: Não há consumidor de eventos do bucket neste projeto; notificações seriam infraestrutura sem uso.
  bucket = "${var.project_name}-site"

  tags = {
    Name = "${var.project_name}-site"
  }
}

# Versionamento: protege contra exclusão/sobrescrita acidental dos arquivos
resource "aws_s3_bucket_versioning" "site" {
  bucket = aws_s3_bucket.site.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Higiene de custo: cancela uploads multipart abandonados após 7 dias
resource "aws_s3_bucket_lifecycle_configuration" "site" {
  bucket = aws_s3_bucket.site.id

  rule {
    id     = "abortar-uploads-incompletos"
    status = "Enabled"

    filter {}

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

# Bloqueia todo acesso público direto ao bucket
resource "aws_s3_bucket_public_access_block" "site" {
  bucket = aws_s3_bucket.site.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Arquivos do site
resource "aws_s3_object" "index" {
  bucket       = aws_s3_bucket.site.id
  key          = "index.html"
  source       = "${path.module}/index.html"
  content_type = "text/html"
  etag         = filemd5("${path.module}/index.html")
}

resource "aws_s3_object" "error" {
  bucket       = aws_s3_bucket.site.id
  key          = "error.html"
  source       = "${path.module}/error.html"
  content_type = "text/html"
  etag         = filemd5("${path.module}/error.html")
}

# --- CloudFront com Origin Access Control ---

resource "aws_cloudfront_origin_access_control" "site" {
  name                              = "${var.project_name}-oac"
  description                       = "Acesso do CloudFront ao bucket S3"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# Política gerenciada da AWS com os cabeçalhos de segurança (HSTS etc.)
data "aws_cloudfront_response_headers_policy" "seguranca" {
  name = "Managed-SecurityHeadersPolicy"
}

resource "aws_cloudfront_distribution" "site" {
  #checkov:skip=CKV_AWS_86: Logging de acesso do CloudFront exigiria um bucket de logs dedicado; fora do escopo da demonstração.
  #checkov:skip=CKV_AWS_68: WAF tem custo mensal por WebACL e está fora do escopo deste workshop introdutório; recomendado em produção.
  #checkov:skip=CKV2_AWS_47: WAF não é usado neste projeto (ver CKV_AWS_68); a regra gerenciada de Log4j só se aplicaria com um WebACL associado.
  #checkov:skip=CKV2_AWS_42: Certificado personalizado exige domínio próprio registrado; a demonstração usa o domínio padrão do CloudFront de propósito.
  #checkov:skip=CKV_AWS_174: Com o certificado padrão do CloudFront, a política TLS é gerenciada pela AWS e navegadores modernos negociam TLS 1.2+; política personalizada exige certificado próprio.
  #checkov:skip=CKV_AWS_310: Failover de origem exigiria um segundo bucket/região; fora do escopo de um site estático de demonstração.
  #checkov:skip=CKV_AWS_374: Site público de demonstração, sem necessidade de restrição geográfica.
  enabled             = true
  default_root_object = "index.html"
  price_class         = "PriceClass_100" # mais barato: EUA, Canadá e Europa

  origin {
    domain_name              = aws_s3_bucket.site.bucket_regional_domain_name
    origin_id                = "s3-${aws_s3_bucket.site.id}"
    origin_access_control_id = aws_cloudfront_origin_access_control.site.id
  }

  default_cache_behavior {
    allowed_methods  = ["GET", "HEAD"]
    cached_methods   = ["GET", "HEAD"]
    target_origin_id = "s3-${aws_s3_bucket.site.id}"

    viewer_protocol_policy = "redirect-to-https"

    response_headers_policy_id = data.aws_cloudfront_response_headers_policy.seguranca.id

    forwarded_values {
      query_string = false

      cookies {
        forward = "none"
      }
    }
  }

  custom_error_response {
    error_code         = 404
    response_code      = 404
    response_page_path = "/error.html"
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }

  tags = {
    Name = "${var.project_name}-cloudfront"
  }
}

# Política do bucket: só o CloudFront pode ler os objetos
data "aws_iam_policy_document" "cloudfront_leitura" {
  statement {
    sid    = "PermitirLeituraCloudFront"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    actions = [
      "s3:GetObject",
    ]

    resources = [
      "${aws_s3_bucket.site.arn}/*",
    ]

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.site.arn]
    }
  }
}

resource "aws_s3_bucket_policy" "site" {
  bucket = aws_s3_bucket.site.id
  policy = data.aws_iam_policy_document.cloudfront_leitura.json
}
