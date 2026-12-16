# 1. VPC principal (10.0.0.0/16)
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name        = "${var.project_name}-VPC"
    Environment = var.use_localstack ? "localstack" : "aws"
  }
}

# 2. Internet Gateway [Lab-IGW] attachée au VPC
resource "aws_internet_gateway" "lab_igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-IGW"
  }
}

# 3. Sous-réseau public [Public-Subnet] (10.0.1.0/24)
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = var.public_az
  map_public_ip_on_launch = true

  tags = {
    Name = "Public-Subnet"
    Tier = "Public"
  }
}

# 4. Sous-réseau privé isolé [Private-Subnet] (10.0.2.0/24)
resource "aws_subnet" "private" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.private_subnet_cidr
  availability_zone       = var.private_az
  map_public_ip_on_launch = false

  tags = {
    Name = "Private-Subnet"
    Tier = "Private-Isolated"
  }
}

# 5. Table de routage publique (0.0.0.0/0 -> Lab-IGW) et association
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.lab_igw.id
  }

  tags = {
    Name = "Public-Route-Table"
  }
}

resource "aws_route_table_association" "public_assoc" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# 6. Security Groups: web_sg [Web-Firewall] & db_sg [DB-Firewall]
resource "aws_security_group" "web_sg" {
  name        = "web_sg"
  description = "Web-Firewall: autorise SSH (22) et HTTP (80) vers le Web Server"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }

  ingress {
    description = "HTTP access"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "Web-Firewall"
  }
}

resource "aws_security_group" "db_sg" {
  name        = "db_sg"
  description = "DB-Firewall: autorise le trafic DB uniquement depuis web_sg"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "Database access from Web Server SG"
    from_port       = var.db_port
    to_port         = var.db_port
    protocol        = "tcp"
    security_groups = [aws_security_group.web_sg.id]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "DB-Firewall"
  }
}

# 7. Compute & Database: Web Server (EC2) dans Public-Subnet & DB Server (EC2) dans Private-Subnet
resource "aws_instance" "web_server" {
  ami                         = var.ami_id
  instance_type               = var.web_instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.web_sg.id]
  associate_public_ip_address = true

  tags = {
    Name = "${var.project_name}-Web-Server"
    Role = "web"
  }
}

resource "aws_instance" "db_server" {
  ami                         = var.ami_id
  instance_type               = var.db_instance_type
  subnet_id                   = aws_subnet.private.id
  vpc_security_group_ids      = [aws_security_group.db_sg.id]
  associate_public_ip_address = false

  tags = {
    Name = "${var.project_name}-DB-Server"
    Role = "database"
  }
}

# Note RDS (pour déploiement AWS Cloud si vous utilisez RDS plutôt qu'une EC2 DB) :
# Ajoutez un second sous-réseau privé dans une autre AZ pour aws_db_subnet_group,
# puis déclarez aws_db_instance avec vpc_security_group_ids = [aws_security_group.db_sg.id]
# et publicly_accessible = false.