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

variable "instance_type" {
  description = "Tipo da instância EC2."
  type        = string
  default     = "t3.micro"
}
