# AWS Networking Infrastructure with Terraform, LocalStack, and Docker

A hands-on lab for designing, provisioning, and validating a segmented AWS-style network locally. Terraform manages the network and EC2 resources through LocalStack in `us-east-1` (`http://localhost:4566`); a separate Docker container serves a small Nginx page on `http://localhost:8080`.

> **Scope:** The EC2 instances are emulated by LocalStack. The Nginx container is a local Docker workload and is **not** deployed into the emulated VPC. This project is intended for learning and local testing, not as a production-ready AWS baseline.

## Architecture

### Architecture diagram

![AWS networking architecture showing the VPC, public and private subnets, internet gateway, route table, security groups, and Terraform resource flow](docs/architecture.jpeg)

*The diagram summarizes the intended network design. In this repository, Terraform provisions the VPC resources and emulated EC2 instances through LocalStack; the Nginx container described below is a separate local Docker workload, not part of the VPC.*

### Topology overview

```text
                         Local machine
  ┌──────────────────────────────────────────────────────────────┐
  │ Docker                                                       │
  │  ┌───────────────────────┐                                   │
  │  │ nginx:alpine          │  host port 8080 → container 80    │
  │  │ web/index.html        │  http://localhost:8080            │
  │  └───────────────────────┘                                   │
  │                                                              │
  │ LocalStack (us-east-1, localhost:4566)                       │
  │  ┌────────────────────────────────────────────────────────┐  │
  │  │ VPC: Lab-VPC — 10.0.0.0/16                              │  │
  │  │ DNS support + DNS hostnames enabled                     │  │
  │  │                                                        │  │
  │  │  ┌─ Public-Subnet — 10.0.1.0/24 ────────────────────┐  │  │
  │  │  │ Web-Server (emulated EC2) · web_sg              │  │  │
  │  │  │ map_public_ip_on_launch = true                  │  │  │
  │  │  └───────────────────┬─────────────────────────────┘  │  │
  │  │                      │ Public-Route-Table              │  │
  │  │                      │ 0.0.0.0/0 → Lab-IGW              │  │
  │  │                      └───────────────┬─────────────────┘  │
  │  │                                      │                    │
  │  │                               Lab-IGW (attached)           │
  │  │                                      │                    │
  │  │  ┌─ Private-Subnet — 10.0.2.0/24 ───────────────────┐  │  │
  │  │  │ Database-Server (emulated EC2) · db_sg           │  │  │
  │  │  │ Isolated: no route to the Internet Gateway       │  │  │
  │  │  └─────────────────────────────────────────────────┘  │  │
  │  │                                                        │  │
  │  │  web_sg: SSH/22 and HTTP/80                            │  │
  │  │  db_sg: database port (default 5432), source web_sg    │  │
  │  └────────────────────────────────────────────────────────┘  │
  └──────────────────────────────────────────────────────────────┘
```

The public subnet is associated with `Public-Route-Table`, which sends `0.0.0.0/0` to `Lab-IGW`. The private subnet has no Internet Gateway route (and no NAT gateway); it remains isolated from internet egress. `db_sg` allows the configured database port only from `web_sg`.

## Repository layout

```text
aws-networking-infrastructure-terraform/
├── provider.tf                 # Terraform/AWS provider and optional LocalStack endpoints
├── variables.tf                # Region, CIDRs, AMI, ports, and other inputs
├── main.tf                     # VPC, subnets, routes, security groups, and instances
├── outputs.tf                  # Resource IDs and emulated instance IPs
├── terraform.tfvars.example    # Example local lab configuration
├── .gitignore                  # Terraform cache/state exclusions
├── docs/
│   └── architecture.jpeg       # Architecture diagram shown in this README
└── web/
    ├── Dockerfile              # nginx:alpine image definition
    └── index.html              # Static lab page served by Nginx
```

Create `terraform.tfvars` locally from the example; it is generated per environment and is not part of the checked-in project files.

## Prerequisites

- Docker Desktop (or Docker Engine) running
- LocalStack CLI: `lstk` / `localstack`
- AWS CLI (`aws`)
- Terraform CLI **1.5.0 or later**
- A shell terminal: Git Bash / UCRT64, Linux, or macOS
- `LOCALSTACK_AUTH_TOKEN` only if required by your LocalStack setup

Check the tools are available:

```bash
docker info
terraform version
aws --version
```

## Quick start

Run the following from the repository root. The Terraform provider is configured to use LocalStack by default (`use_localstack = true` in the example variables file).

### 1. Start LocalStack

If your setup requires an auth token, export it in your shell (do not paste a real token into source control):

```bash
export LOCALSTACK_AUTH_TOKEN="<your-localstack-auth-token>"
```

Start LocalStack and verify that its services endpoint is available on port `4566`:

```bash
docker info
lstk start -d
lstk status services
docker ps --filter "publish=4566"
```

On Windows PowerShell, set the token with `$env:LOCALSTACK_AUTH_TOKEN = "..."` instead. LocalStack should report its services as running and the container should publish port `4566`.

### 2. Check the local AMI and configure Terraform

The example uses `ami-df5de72bdb3b`. Confirm the image available in your LocalStack environment; if necessary, replace `ami_id` in your local `terraform.tfvars` with an image ID returned by the query:

```bash
AWS_ACCESS_KEY_ID=test \
AWS_SECRET_ACCESS_KEY=test \
AWS_DEFAULT_REGION=us-east-1 \
aws --endpoint-url=http://localhost:4566 \
  --region us-east-1 \
  ec2 describe-images \
  --owners self
```

Prepare your local variable file:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Review `terraform.tfvars`, especially `ami_id`, `ssh_allowed_cidr`, and the LocalStack endpoint. The example targets `us-east-1`, `http://localhost:4566`, and the `10.0.0.0/16` VPC range.

### 3. Initialize, validate, plan, and apply

```bash
terraform init
terraform validate
terraform plan -var-file="terraform.tfvars"
terraform apply -var-file="terraform.tfvars" -auto-approve
```

Review the plan before applying, even in a local lab. Terraform will print resource IDs and instance IPs after a successful apply. The outputs currently declared in `outputs.tf` are:

- `vpc_id`, `igw_id`, `public_subnet_id`, `private_subnet_id`
- `web_security_group_id`, `db_security_group_id`
- `web_server_id`, `web_server_public_ip`
- `db_server_id`, `db_server_private_ip`

The security group and IP output names above reflect the Terraform configuration in this repository. Some walkthroughs may call them `web_sg_id`, `db_sg_id`, `web_server_pub_ip`, and `db_server_priv_ip`; those are aliases, not the output names currently defined here.

### 4. Verify resources

Query LocalStack explicitly so the AWS CLI does not target a real AWS account:

```bash
AWS_ACCESS_KEY_ID=test \
AWS_SECRET_ACCESS_KEY=test \
AWS_DEFAULT_REGION=us-east-1 \
aws --endpoint-url=http://localhost:4566 \
  --region us-east-1 \
  ec2 describe-vpcs
```

For a visual view, open the [LocalStack Resource Browser](https://app.localstack.cloud), connect it to `localhost.localstack.cloud:4566`, select region `us-east-1`, and inspect the VPC, subnets, route table, security groups, and instances.

### 5. Build and run the local Nginx page

The Docker build context is the `web/` directory, where the `Dockerfile` and `index.html` are located:

```bash
docker build -t lab-web-nginx:alpine ./web
docker run -d --name lab-web-container -p 8080:80 lab-web-nginx:alpine
curl -I http://localhost:8080
```

Open [http://localhost:8080](http://localhost:8080) to view the page. An HTTP `200 OK` response is expected. This Docker-only step can be run independently of Terraform and LocalStack, making it a fallback demonstration when LocalStack is stopped.

If port `8080` or the container name is already in use, stop/remove the existing container or choose a different host port/name.

### 6. Clean up

Destroy Terraform-managed LocalStack resources before stopping LocalStack:

```bash
terraform destroy -var-file="terraform.tfvars" -auto-approve
docker rm -f lab-web-container
localstack stop
```

If your installation uses the `lstk` command, use its corresponding stop command (`lstk stop`). Terraform state is local to this working directory; keep it until destroy completes successfully. Remove local state and generated files only when you no longer need them.

## Configuration reference

The example configuration in `terraform.tfvars.example` includes the main inputs:

| Input | Example/default | Purpose |
|---|---:|---|
| `aws_region` | `us-east-1` | AWS/LocalStack region |
| `use_localstack` | `true` | Direct provider requests to LocalStack when enabled |
| `localstack_endpoint` | `http://localhost:4566` | LocalStack endpoint |
| `vpc_cidr` | `10.0.0.0/16` | VPC address range |
| `public_subnet_cidr` | `10.0.1.0/24` | Public subnet range |
| `private_subnet_cidr` | `10.0.2.0/24` | Isolated private subnet range |
| `db_port` | `5432` | Database security group ingress port (for example, PostgreSQL) |
| `ssh_allowed_cidr` | `0.0.0.0/0` | Allowed SSH source CIDR for the web security group |

Other variables configure project naming, availability zones, AMI ID, and instance types. Refer to `variables.tf` and the example variables file for the complete list.

## Security and AWS migration notes

- **Restrict SSH.** The lab default `ssh_allowed_cidr = "0.0.0.0/0"` is intentionally broad. Set it to a trusted address range (for example, your fixed public IP as `<your-ip>/32`) before any real AWS deployment.
- **Do not commit credentials or state.** Keep auth tokens, credentials, `terraform.tfvars` when it contains sensitive values, `.terraform/`, `*.tfstate`, and `*.tfstate.*` out of Git. The repository `.gitignore` excludes the Terraform working directory, state files, `.terraform.lock.hcl`, local variable files, and `.env` files. Review it before adding generated files; never put tokens in source files. Large provider/cache files can exceed GitHub's file limits and cause push rejections such as `GH001`.
- **Treat LocalStack as an emulator.** A successful local apply does not validate all AWS service behavior, quotas, routing behavior, or security posture. Validate carefully in a disposable AWS account before relying on a real deployment.
- **Use protected remote state in AWS.** For shared or production environments, configure encrypted remote state with access control, versioning, and locking as appropriate. Apply IAM least privilege and use a secure credentials provider rather than hard-coded keys.
- **Plan teardown and cost.** Review the Terraform plan and destroy temporary real-AWS resources when finished to avoid ongoing charges. Verify cleanup before removing state.
- **Review network design before production.** This lab has no NAT gateway, and the private subnet is intentionally isolated. Add production requirements (availability, egress controls, monitoring, backups, and managed database design) explicitly rather than assuming the lab is production-ready.

## License

No license is currently specified. Add a `LICENSE` file if you intend to grant reuse rights for this project.
