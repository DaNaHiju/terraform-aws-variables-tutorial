# Terraform AWS Variables Tutorial

Complete HashiCorp Terraform Variables tutorial adapted for AWS Free Tier.
Covers all variable types: string, number, bool, list, map + validation + tfvars.

---

## Architecture

```
Internet
    │
    ▼
[ALB] ← public subnets (us-east-1a, us-east-1b)
    │
    ▼
[EC2 t3.micro x2] ← private subnets
    │
    ▼
[NAT Gateway] → Internet (outbound only)
```

---

## AWS Resources Created

- VPC + Internet Gateway
- 2 Public Subnets + 2 Private Subnets
- NAT Gateway + Elastic IP
- Application Load Balancer + Target Group
- 2x EC2 t3.micro (Amazon Linux 2)
- Security Groups (ALB + EC2 layers)

---

## Prerequisites

- Terraform >= 1.2
- AWS CLI configured (`aws configure`)
- AWS Account (Free Tier eligible)

---

## Quick Start

```bash
# 1. Clone
git clone https://github.com/YOURUSERNAME/terraform-aws-variables-tutorial
cd terraform-aws-variables-tutorial

# 2. Create your tfvars (gitignored - not committed)
cp terraform.tfvars.example terraform.tfvars
# Edit values as needed

# 3. Deploy
terraform init
terraform plan
terraform apply

# 4. Visit the output URL in your browser
# public_dns_name = "project-alpha-dev-alb-xxxx.us-east-1.elb.amazonaws.com"

# 5. ALWAYS destroy when done
terraform destroy
```

---

## Variable Types Covered

| Step | Variable | Type | Concept |
|------|----------|------|---------|
| 2 | `aws_region`, `vpc_cidr_block` | `string` | Basic parameterization |
| 3 | `instance_count` | `number` | Scale resources dynamically |
| 4 | `enable_vpn_gateway` | `bool` | Conditional resource creation |
| 5 | `public/private_subnet_cidr_blocks` | `list(string)` | `slice()` function |
| 6 | `resource_tags` | `map(string)` | DRY tagging with `locals` |
| 7 | `ec2_instance_type` | no default | `-var` CLI flag |
| 8 | `ec2_instance_type` | validation block | Block invalid inputs |
| 9 | All variables | `terraform.tfvars` | Environment files |

---

## Key Concepts

- **`locals`** — Single tag block applied to all resources (DRY)
- **`slice()`** — Pick CIDRs dynamically based on subnet count
- **`count = bool ? 1 : 0`** — Create or skip resources conditionally
- **`merge()`** — Combine common tags with resource-specific Name
- **`validation`** — Reject invalid values before plan runs
- **`terraform.tfvars`** — Separate values from configuration

---

## Project Files

    ├── main.tf                    # All AWS resources
    ├── variables.tf               # Variable declarations + validation
    ├── outputs.tf                 # Outputs (public DNS)
    ├── terraform.tfvars           # Your values (gitignored!)
    ├── terraform.tfvars.example   # Safe template to commit
    └── .gitignore

---

## Cost Warning

| Service | Cost |
|---------|------|
| NAT Gateway | $0.045/hr |
| ALB | $0.0225/hr |
| EC2 t3.micro x2 | Free Tier |
| **3hr session total** | **~$0.21** |

⚠️ Always run `terraform destroy` after finishing!

---

## Next Steps

- [ ] Terraform Modules
- [ ] Remote State (S3 backend)
- [ ] GitHub Actions CI/CD Pipeline
