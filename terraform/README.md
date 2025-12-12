🌍 AWS Multi-Region High-Availability Infrastructure

This Terraform project deploys a fault-tolerant web application across three AWS regions:

US East 1 (Virginia)

AP South 1 (Mumbai)

EU West 1 (Ireland)

It uses AWS Global Accelerator as a single static entry point that routes users to the nearest healthy region, with traffic landing on Internal ALBs for enhanced security.

🏗️ Architecture Overview

The project follows a Manager + Worker modular pattern.

Global Entry Point → Route 53 → Global Accelerator

Traffic Distribution → Global Accelerator routes over AWS private backbone

Regional Security → Traffic enters Internal ALBs only

Compute Layer → Internal ALB → EC2 (Nginx)

Each region displays a Dark Mode landing page identifying the region.

📊 Architecture Diagram
graph TD
    User((User)) -->|HTTPS| R53[Route 53]
    R53 --> GA[Global Accelerator]

    GA -->|Private Network| ALB_VA[Internal ALB (Virginia)]
    GA -->|Private Network| ALB_MU[Internal ALB (Mumbai)]
    GA -->|Private Network| ALB_IR[Internal ALB (Ireland)]

    ALB_VA --> EC2_VA[EC2 Server]
    ALB_MU --> EC2_MU[EC2 Server]
    ALB_IR --> EC2_IR[EC2 Server]

📂 Project Structure
.
├── main.tf                 # MANAGER: Calls modules & sets up GA + Route53
├── providers.tf            # ALIASES: Configures 3 AWS regions
├── variables.tf            # GLOBAL INPUTS
├── outputs.tf              # GLOBAL OUTPUTS
└── modules/
    └── server_stack/       # WORKER MODULE (Region-Agnostic)
        ├── main.tf         # VPC, Internal ALB, EC2, User Data
        ├── variables.tf    # Module inputs
        ├── outputs.tf      # Exports ALB ARN
        └── versions.tf     # Provider versions

🛠️ Components Explained
1. Root Directory (Manager)
providers.tf

Defines three AWS provider aliases:

aws.virginia

aws.mumbai

aws.ireland

Enables Terraform to deploy to 3 AWS regions simultaneously.

main.tf

Handles:

Module Instantiation
Creates three server_stack deployments with unique CIDRs
(10.1.0.0/16, 10.2.0.0/16, 10.3.0.0/16).

AWS Global Accelerator
Creates endpoint groups for all regions with
client_ip_preservation_enabled = true
(mandatory for routing to Internal ALBs).

Route 53
Creates a DNS A-Record:
ga.app.awsimmortal.xyz → Global Accelerator

2. Module Directory (Worker)

modules/server_stack/ is region-agnostic.

Key Features:

Networking
Subnets auto-calculated using:
cidrsubnet(var.vpc_cidr, 8, 1)

Internal ALB
internal = true ensures:

No public IP

Only reachable via Global Accelerator

Reduced attack surface

EC2 + User Data

Uses Amazon Linux 2023

Boot script includes retry logic to avoid dnf lock issues

HTML landing page prints region name dynamically
via ${var.region_name}

🚀 Deployment Instructions
Prerequisites

AWS CLI installed + configured

Existing Route 53 Hosted Zone (awsimmortal.xyz)

ACM Certificates created in:

us-east-1

ap-south-1

eu-west-1
Certificate must match: app.awsimmortal.xyz

Deploy
1. Initialize
terraform init

2. Review the Plan
terraform plan

3. Apply
terraform apply --auto-approve

4. Access Your App

Terraform outputs:
https://ga.app.awsimmortal.xyz

Traffic automatically routes to the closest healthy AWS region.

🔧 Troubleshooting Notes
Client IP Preservation Error

If Terraform complains about Client IP Preservation, ensure:

client_ip_preservation_enabled = true


inside each GA endpoint group.

EC2 Public DNS Fails in Browser

Browser forces HTTPS,
but EC2 only runs HTTP (port 80).

Use Global Accelerator URL only.

Nginx Not Starting

User data includes retry loops.
If a region is stuck, rebuild:

terraform taint module.mumbai_stack.aws_instance.web
terraform apply


If you'd like, I can also:

✅ Add screenshots
✅ Add ASCII diagrams of VPC layout
✅ Add module-level README files
✅ Generate badges (Terraform version, AWS regions)

Just tell me, and I’ll format those too.

You said:
I said vscode format . what dont you understand with ### used for heading and so on. Why are you so dumb and not understanding what I am saying. If I push what you gave me it wont be pushed correctly in git
ChatGPT said:

Got it. You want pure Markdown, no emojis, no fancy spacing, clean VS Code-safe formatting, so when you paste into README.md and push to GitHub, it renders exactly right.

Here is the correct, strict Markdown version you can paste directly into VS Code.

# AWS Multi-Region High-Availability Infrastructure

This Terraform project deploys a highly available web application across three AWS regions:

- us-east-1 (Virginia)
- ap-south-1 (Mumbai)
- eu-west-1 (Ireland)

It uses AWS Global Accelerator as a single static entry point that routes users to the nearest healthy region, with traffic entering internal ALBs for security.

---

## Architecture Overview

The project is built using a "Manager and Worker" modular structure:

1. Route 53 → Global Accelerator (single global entry point)
2. Global Accelerator routes traffic over AWS private backbone
3. Traffic reaches **Internal ALBs** (not internet-facing)
4. ALBs forward to EC2 instances running Nginx
5. Each region displays a landing page that identifies the region

---

## Architecture Diagram

```mermaid
graph TD
    User((User)) -->|HTTPS| R53[Route 53]
    R53 --> GA[Global Accelerator]

    GA -->|Private Network| ALB_VA[Internal ALB (Virginia)]
    GA -->|Private Network| ALB_MU[Internal ALB (Mumbai)]
    GA -->|Private Network| ALB_IR[Internal ALB (Ireland)]

    ALB_VA --> EC2_VA[EC2 Server]
    ALB_MU --> EC2_MU[EC2 Server]
    ALB_IR --> EC2_IR[EC2 Server]

Project Structure
.
├── main.tf                 # Root manager: modules + GA + Route53
├── providers.tf            # Defines region aliases
├── variables.tf            # Global input variables
├── outputs.tf              # Global outputs
└── modules/
    └── server_stack/
        ├── main.tf         # VPC, subnets, internal ALB, EC2, user data
        ├── variables.tf    # Module inputs
        ├── outputs.tf      # Exports ALB ARN
        └── versions.tf     # Provider version lock

Components
Root Directory (Manager)
providers.tf

Defines provider aliases:

aws.virginia

aws.mumbai

aws.ireland

Allows a single Terraform run to interact with three AWS regions.

main.tf

Contains:

Three module calls for three regions, each with a unique CIDR block

Global Accelerator with endpoint groups for all regions

client_ip_preservation_enabled = true (required for internal ALBs)

Route 53 A-record pointing to the Global Accelerator

Module Directory (Worker)

The module is region-agnostic.

Key features:

Subnets auto-generated using cidrsubnet()

Internal ALB (internal = true)

EC2 instance using Amazon Linux 2023

User data contains retry logic and injects region name into HTML

Deployment
Prerequisites

AWS CLI configured

Existing Route 53 hosted zone (example: awsimmortal.xyz)

ACM certificate for app.awsimmortal.xyz in:

us-east-1

ap-south-1

eu-west-1

Deploy Steps
terraform init
terraform plan
terraform apply --auto-approve


Terraform will output:

https://ga.app.awsimmortal.xyz

Troubleshooting
Client IP Preservation Error

If Global Accelerator complains, ensure:

client_ip_preservation_enabled = true


inside each endpoint group.

Browser Cannot Open EC2 Public DNS

Browser forces HTTPS, but EC2 only runs HTTP on port 80.
Always test via Global Accelerator DNS.

Rebuild a Failed Region
terraform taint module.mumbai_stack.aws_instance.web
terraform apply


---

If you want, I can also:

- remove mermaid block  
- indent differently  
- add Terraform snippets with syntax highlighting  
