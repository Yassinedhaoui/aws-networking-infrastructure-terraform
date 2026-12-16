variable "aws_region" {
  description = "Région AWS ciblée"
  type        = string
  default     = "us-east-1"
}

variable "use_localstack" {
  description = "Activer les endpoints locaux LocalStack (true pour LocalStack, false pour AWS Cloud)"
  type        = bool
  default     = true
}

variable "localstack_endpoint" {
  description = "URL de l'endpoint LocalStack"
  type        = string
  default     = "http://localhost:4566"
}

variable "project_name" {
  description = "Préfixe de nommage des ressources"
  type        = string
  default     = "Lab"
}

variable "vpc_cidr" {
  description = "Bloc CIDR du VPC principal"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "Bloc CIDR du sous-réseau public [Public-Subnet]"
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_subnet_cidr" {
  description = "Bloc CIDR du sous-réseau privé [Private-Subnet]"
  type        = string
  default     = "10.0.2.0/24"
}

variable "public_az" {
  description = "Zone de disponibilité du sous-réseau public"
  type        = string
  default     = "us-east-1a"
}

variable "private_az" {
  description = "Zone de disponibilité du sous-réseau privé"
  type        = string
  default     = "us-east-1b"
}

variable "ami_id" {
  description = "Identifiant AMI découvert via ec2 describe-images"
  type        = string
  default     = "ami-df5de72bdb3b"
}

variable "web_instance_type" {
  description = "Type d'instance EC2 pour le serveur web"
  type        = string
  default     = "t3.micro"
}

variable "db_instance_type" {
  description = "Type d'instance EC2 pour le serveur de base de données"
  type        = string
  default     = "t3.micro"
}

variable "db_port" {
  description = "Port d'écoute de la base de données (ex. 5432 pour PostgreSQL ou 3306 pour MySQL)"
  type        = number
  default     = 5432
}

variable "ssh_allowed_cidr" {
  description = "CIDR autorisé pour SSH (Port 22) sur web_sg"
  type        = string
  default     = "0.0.0.0/0"
}