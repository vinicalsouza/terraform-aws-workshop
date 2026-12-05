output "bucket_name" {
  description = "Nome do bucket S3 do site."
  value       = aws_s3_bucket.site.id
}

output "cloudfront_url" {
  description = "URL pública do site via CloudFront (HTTPS)."
  value       = "https://${aws_cloudfront_distribution.site.domain_name}"
}

output "cloudfront_distribution_id" {
  description = "ID da distribuição CloudFront."
  value       = aws_cloudfront_distribution.site.id
}
