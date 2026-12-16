AWS Networking Infrastructure (10.0.0.0/16) with Terraform, LocalStack & Docker

End-to-end guide to design, provision, and validate a segmented AWS network architecture (10.0.0.0/16) locally using Terraform, LocalStack (us-east-1, port 4566), and Docker (nginx:alpine on port 8080).

Architecture Overview

VPC: Lab-VPC (10.0.0.0/16, DNS support & DNS hostnames enabled)

Internet Gateway: Lab-IGW attached to Lab-VPC

Public Subnet: Public-Subnet (10.0.1.0/24, map_public_ip_on_launch = true) associated with Public-Route-Table (0.0.0.0/0 -> Lab-IGW)

Private Subnet: Private-Subnet (10.0.2.0/24, isolated without route to IGW)

Security Groups:

web_sg (Web-Firewall): allows SSH (22) and HTTP (80)

db_sg (DB-Firewall): allows database traffic (db_port, default 5432) from web_sg

Compute Instances (EC2 emulated in LocalStack):

Web-Server in Public-Subnet (10.0.1.0/24) with web_sg

Database-Server in Private-Subnet (10.0.2.0/24) with db_sg

Local Web Container (Docker): nginx:alpine container exposed on http://localhost:8080

Prerequisites

Make sure the following tools are installed and running on your machine:

Docker Desktop (Docker Engine running)

LocalStack CLI (@localstack/lstk or localstack) and a Personal Auth Token (LOCALSTACK_AUTH_TOKEN) if required by your setup

AWS CLI (aws)

Terraform CLI (>= 1.5.0)

VS Code + terminal (Git Bash / UCRT64 / Linux / macOS)

Step-by-Step Guide (From A to Z)

Step 1: Prepare LocalStack & Start Docker

Install the LocalStack CLI (optional if already installed) and export your Personal Auth Token:

lstk start
export LOCALSTACK_AUTH_TOKEN="your-localstack-auth-token"



Verify Docker is running and start LocalStack in detached mode:

docker info
lstk start -d



Check that LocalStack is active on port 4566:

lstk status services
docker ps --filter "publish=4566"



Expected result: The LocalStack container is Up / healthy with port mapping 4566->4566/tcp.

Step 2: Discover Local AMI & Prepare Project Files

Query LocalStack (us-east-1 on http://localhost:4566) to verify/retrieve the AMI ID (e.g., ami-df5de72bdb3b):

AWS_ACCESS_KEY_ID=test \
AWS_SECRET_ACCESS_KEY=test \
AWS_DEFAULT_REGION=us-east-1 \
aws --endpoint-url=http://localhost:4566 \
  --region us-east-1 \
  ec2 describe-images \
  --owners self



Navigate to the Terraform project directory and create/prepare terraform.tfvars from terraform.tfvars.example:

cd aws-vpc-terraform
cp terraform.tfvars.example terraform.tfvars



Expected result: Your project contains provider.tf, variables.tf, main.tf, outputs.tf, terraform.tfvars.example, and terraform.tfvars.

Step 3: Initialize, Plan & Apply Terraform Infrastructure

Initialize Terraform providers:

terraform init



Validate syntax and configuration:

terraform validate



Preview the execution plan:

terraform plan -var-file="terraform.tfvars"



Apply the infrastructure to LocalStack:

terraform apply -var-file="terraform.tfvars" -auto-approve



Expected result: Apply complete! with outputs displaying vpc_id, igw_id, public_subnet_id, private_subnet_id, web_sg_id, db_sg_id, web_server_id, web_server_pub_ip, db_server_id, and db_server_priv_ip.

Step 4: Verify Resources in LocalStack (CLI & Resource Browser)

Verify created EC2 / VPC resources via AWS CLI against LocalStack:

AWS_ACCESS_KEY_ID=test \
AWS_SECRET_ACCESS_KEY=test \
AWS_DEFAULT_REGION=us-east-1 \
aws --endpoint-url=http://localhost:4566 \
  --region us-east-1 \
  ec2 describe-vpcs



Optionally inspect resources visually in the LocalStack Resource Browser (https://app.localstack.cloud connected to localhost.localstack.cloud:4566 in region us-east-1) under EC2 / VPC / Subnets.

Step 5: Build & Run the Local Nginx Web Container (http://localhost:8080)

This step can also be used as a Docker-only fallback if LocalStack is stopped.

Build the nginx:alpine Docker image:

docker build -t lab-web-nginx:alpine .



Run the container on port 8080:

docker run -d --name lab-web-container -p 8080:80 lab-web-nginx:alpine



Test the HTTP endpoint:

curl -I http://localhost:8080



Expected result: HTTP 200 OK response, and the page loads at http://localhost:8080.

Step 6: Cleanup (Destroy Resources & Stop Containers)

When you finish testing, clean up Terraform resources and stop/remove the Docker container and LocalStack:

# Destroy Terraform-managed resources on LocalStack
terraform destroy -var-file="terraform.tfvars" -auto-approve

# Stop and remove the local Nginx container
docker rm -f lab-web-container

# Stop LocalStack (optional)
localstack stop



Security & Production Notes

Restrict ssh_allowed_cidr (0.0.0.0/0 in lab) to a trusted IP range before targeting a real AWS account.

Never commit terraform.tfstate, terraform.tfstate.*, .terraform/, or secret tokens/credentials to GitHub.

For real AWS environments, configure remote state storage with encryption, enforce least-privilege IAM policies, and run terraform destroy after test environments to avoid unwanted cloud charges.
