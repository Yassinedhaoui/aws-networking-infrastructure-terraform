output "vpc_id" {
  description = "ID du VPC (10.0.0.0/16)"
  value       = aws_vpc.main.id
}

output "igw_id" {
  description = "ID de l'Internet Gateway [Lab-IGW]"
  value       = aws_internet_gateway.lab_igw.id
}

output "public_subnet_id" {
  description = "ID du sous-réseau public [Public-Subnet]"
  value       = aws_subnet.public.id
}

output "private_subnet_id" {
  description = "ID du sous-réseau privé [Private-Subnet]"
  value       = aws_subnet.private.id
}

output "web_security_group_id" {
  description = "ID du Security Group web_sg [Web-Firewall]"
  value       = aws_security_group.web_sg.id
}

output "db_security_group_id" {
  description = "ID du Security Group db_sg [DB-Firewall]"
  value       = aws_security_group.db_sg.id
}

output "web_server_id" {
  description = "ID de l'instance EC2 Web Server"
  value       = aws_instance.web_server.id
}

output "web_server_public_ip" {
  description = "IP publique du Web Server"
  value       = aws_instance.web_server.public_ip
}

output "db_server_id" {
  description = "ID de l'instance EC2 Database Server"
  value       = aws_instance.db_server.id
}

output "db_server_private_ip" {
  description = "IP privée du Database Server"
  value       = aws_instance.db_server.private_ip
}