variable "aws_region" {
  description = "Região da AWS onde os recursos serão criados."
  type        = string
  default     = "sa-east-1"
}

variable "project_name" {
  description = "Nome do projeto, usado como prefixo nas tags e nos nomes dos recursos."
  type        = string
  default     = "workshop-mauro-vpc-ec2"
}

variable "ssh_allowed_cidr" {
  description = "CIDR autorizado a acessar a instância via SSH (porta 22). Troque pelo seu IP público com /32 (ex.: \"187.44.10.25/32\") antes de aplicar. O padrão é um IP de documentação (RFC 5737) que não pertence a ninguém — ou seja, o SSH nasce fechado para todos até você liberar o seu IP."
  type        = string
  default     = "203.0.113.10/32"
}

variable "instance_type" {
  description = "Tipo da instância EC2."
  type        = string
  default     = "t3.micro"
}
