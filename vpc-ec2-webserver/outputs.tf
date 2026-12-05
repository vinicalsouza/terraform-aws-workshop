output "vpc_id" {
  description = "ID da VPC criada."
  value       = aws_vpc.principal.id
}

output "instance_id" {
  description = "ID da instância EC2."
  value       = aws_instance.web.id
}

output "public_ip" {
  description = "IP público da instância EC2."
  value       = aws_instance.web.public_ip
}

output "url" {
  description = "URL do site servido pelo Nginx."
  value       = "http://${aws_instance.web.public_ip}"
}
