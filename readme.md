# Multi-Tier Web Application & Observability on AWS

![AWS](https://img.shields.io/badge/AWS-VPC%20%7C%20EC2%20%7C%20SSM-FF9900?style=flat&logo=amazonaws&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-IaC-7B42BC?style=flat&logo=terraform&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?style=flat&logo=docker&logoColor=white)
![Prometheus](https://img.shields.io/badge/Prometheus-Metrics-E6522C?style=flat&logo=prometheus&logoColor=white)
![Grafana](https://img.shields.io/badge/Grafana-Dashboards-F46800?style=flat&logo=grafana&logoColor=white)

This project provisions a multi-tier cloud infrastructure on **Amazon Web Services (AWS)** using **Terraform (Infrastructure as Code)**. The architecture focuses on network isolation, least-privilege security without public SSH access, cost efficiency, and centralized observability across metrics and logs.

---

### Network & Architecture Flow
The infrastructure runs within a single **AWS VPC (Single Availability Zone)** divided into two `/28` network segments:
1. **Public Subnet:**
  - **Nginx Reverse Proxy (EC2 + Elastic IP):** The single external HTTP entry point forwarding requests to the application tier in the private subnet.
  - **Custom NAT Instance (EC2):** Acts as the outbound gateway for private subnet instances to download system packages and Docker images without exposing inbound access from the internet.
2. **Private Subnet:**
  - **Application & Database Server (EC2):** Runs **Odoo 17.0** and **PostgreSQL 15** inside Docker containers.
  - **Monitoring & Observability Node (EC2):** Runs **Prometheus, Grafana, and Loki** to collect and visualize metrics and logs across the environment.

---

## Key Highlights: Security & Cost Optimization

- **Zero Public SSH (No Bastion Host):** Port `22` is closed to the internet. Server administration and internal access to Grafana and Prometheus are handled via **AWS Systems Manager (SSM) Session Manager** and **SSM Port Forwarding**.
- **Least-Privilege Security Groups:** Inter-tier firewall rules are tightly scoped (such as Loki port `3100`, Node Exporter, and cAdvisor allowed only between designated security groups, with rule separation to avoid circular dependencies in Terraform).
- **Cost-Efficient Outbound Routing:** Uses a **Custom NAT Instance** instead of an AWS NAT Gateway to keep lab operating costs low.

---

## Tech Stack

| Category | Technology / Service | Purpose |
| :--- | :--- | :--- |
| **Cloud Provider** | AWS (VPC, EC2, EIP, IAM, SSM) | Compute, networking, and secure access |
| **IaC** | Terraform | Automated infrastructure provisioning and state management |
| **Containerization** | Docker & Docker Compose | Container orchestration for application and monitoring services |
| **Web & App Tier** | Nginx, Odoo 17.0, PostgreSQL 15 | Reverse proxy, ERP web application, and relational database |
| **Metrics** | Prometheus, Node Exporter, cAdvisor | Host health and container resource metrics scraping |
| **Logging** | Loki & Promtail | Centralized container and system log aggregation |
| **Visualization** | Grafana | Visual dashboards for metrics and logs |

---

## Project Structure

```text
.
├── main.tf                 # VPC, Subnets, Route Tables, IGW, & EC2 Instances
├── security_groups.tf      # Least-privilege firewall rules across tiers
├── iam.tf                  # IAM Roles & Instance Profiles for AWS SSM
├── variables.tf            # Configuration variables
├── outputs.tf              # Public IP, Private IP, and Instance ID outputs
├── scripts/                # User-data scripts for bootstrapping Docker & services
│   ├── nginx_setup.sh
│   ├── app_setup.sh
│   └── monitoring_setup.sh
├── docs/                   # Architecture diagram and dashboard screenshots
└── LICENSE
```
*(Adjust filenames above to match your local repository structure)*

---

## Prerequisites

Before running this project, ensure your local machine has:
- [Terraform](https://developer.hashicorp.com/terraform/downloads) (`>= 1.5.0`)
- [AWS CLI](https://aws.amazon.com/cli/) configured (`aws configure`)
- [AWS Session Manager Plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html) for shell sessions and port forwarding

---

## Deployment Guide

### 1. Clone Repository
```bash
git clone [https://github.com/rizkynazalardiansyahtkj-create/](https://github.com/rizkynazalardiansyahtkj-create/)<repo-name>.git
cd <repo-name>
```

### 2. Initialize & Validate Terraform
```bash
terraform init
terraform validate
terraform plan
```

### 3. Provision Infrastructure
```bash
terraform apply -auto-approve
```
Note the `Instance ID` and Nginx `Public IP` from the Terraform outputs.

---

## Accessing & Verifying Services

### Access the Web Application (Odoo)
Open a browser and navigate to the Nginx Reverse Proxy Elastic IP:
```text
http://<NGINX_ELASTIC_IP>
```

### Access Grafana Dashboard (via SSM Port Forwarding)
Because the Monitoring Node is in a private subnet, forward port `3000` to `localhost`:
```bash
aws ssm start-session \
  --target <monitoring-instance-id> \
  --document-name AWS-StartPortForwardingSession \
  --parameters '{"portNumber":["3000"],"localPortNumber":["3000"]}'
```
Once connected, open `http://localhost:3000` in your browser.

### Verify Observability
- **Metrics (Prometheus):** Check target status (`Node Exporter` and `cAdvisor`) across all nodes under *Status > Targets*.
- **Logs (Loki + Promtail):** Open *Explore* in Grafana, select the **Loki** data source, and query container logs.

---

## Cleanup (Avoiding Idle Costs)

When finished testing, stop instances or destroy all provisioned AWS resources:
```bash
terraform destroy -auto-approve
```

---

## Planned Improvements (v2)

- [ ] Integrate an **Amazon S3 Gateway Endpoint** for private automated PostgreSQL (`pg_dump`) backups without traversing the NAT Instance.
- [ ] Configure a **Custom Domain & HTTPS (SSL/TLS)** using DuckDNS and Let's Encrypt on Nginx.
- [ ] Automate post-provisioning configuration with **Ansible** so configuration changes persist across rebuilds.

---

## Author

**Rizky Nazal Ardiansyah**  
*Cloud & Infrastructure Enthusiast*  
- GitHub: [@rizkynazalardiansyahtkj-create](https://github.com/rizkynazalardiansyahtkj-create)
- LinkedIn: [Rizky Nazal Ardiansyah](https://linkedin.com/in/<linkedin-handle>)

## License

This project is licensed under the terms in the [LICENSE](./LICENSE) file.
