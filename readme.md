# Multi-Tier Web Application & Observability on AWS

![AWS](https://img.shields.io/badge/AWS-VPC%20%7C%20EC2%20%7C%20SSM-FF9900?style=flat&logo=amazonaws&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-IaC-7B42BC?style=flat&logo=terraform&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?style=flat&logo=docker&logoColor=white)
![Prometheus](https://img.shields.io/badge/Prometheus-Metrics-E6522C?style=flat&logo=prometheus&logoColor=white)
![Grafana](https://img.shields.io/badge/Grafana-Dashboards-F46800?style=flat&logo=grafana&logoColor=white)

Proyek ini membangun infrastruktur cloud *multi-tier* di atas **Amazon Web Services (AWS)** yang di-provision secara otomatis menggunakan **Terraform (Infrastructure as Code)**. Arsitektur ini dirancang dengan fokus pada isolasi jaringan, keamanan *least-privilege* tanpa akses SSH publik, efisiensi biaya, serta sistem *observability* (metrik dan agregasi log) yang terpusat.

---

## Architecture Overview

![Architecture Diagram](./docs/architecture-diagram.png)
*(Ganti path di atas dengan lokasi gambar diagram arsitektur draw.io kamu)*

### Alur Jaringan & Arsitektur
Infrastruktur berjalan di dalam satu **AWS VPC (Single Availability Zone)** yang dibagi menjadi dua segmen jaringan (`/28`):
1. **Public Subnet:**
   * **Nginx Reverse Proxy (EC2 + Elastic IP):** Satu-satunya pintu masuk lalu lintas HTTP dari internet yang meneruskan request ke *application tier* di *private subnet*.
   * **Custom NAT Instance (EC2):** Bertindak sebagai gerbang *outbound* bagi instans di *private subnet* untuk mengunduh paket sistem dan *Docker image* tanpa membuka akses *inbound* dari internet.
2. **Private Subnet:**
   * **Application & Database Server (EC2):** Menjalankan **Odoo 17.0** dan **PostgreSQL 15** di dalam container Docker.
   * **Monitoring & Observability Node (EC2):** Menjalankan **Prometheus, Grafana, dan Loki** untuk mengumpulkan serta memvisualisasikan metrik dan log dari seluruh server secara terpusat.

---

## Key Highlights: Security & Cost Optimization

* **Zero Public SSH (No Bastion Host):** Seluruh port `22` ditutup dari internet. Administrasi server dan akses internal ke dashboard Grafana/Prometheus dilakukan sepenuhnya melalui **AWS Systems Manager (SSM) Session Manager** dan *SSM Port Forwarding*.
* **Least-Privilege Security Groups:** Aturan firewall antar-tier dikonfigurasi secara ketat (seperti port Loki `3100`, Node Exporter, dan cAdvisor yang hanya dibuka untuk komunikasi internal antar-Security Group, dengan pemisahan rule untuk menghindari *circular dependency* di Terraform).
* **Cost-Efficient Outbound Routing:** Menggunakan **Custom NAT Instance** sebagai pengganti AWS NAT Gateway untuk menekan biaya operasional lab secara signifikan.

---

## Tech Stack

| Kategori | Teknologi / Layanan | Fungsi |
| :--- | :--- | :--- |
| **Cloud Provider** | AWS (VPC, EC2, EIP, IAM, SSM) | Infrastruktur komputasi, jaringan, dan akses aman |
| **IaC** | Terraform | Provisioning & manajemen state infrastruktur otomatis |
| **Containerization** | Docker & Docker Compose | Orkestrasi aplikasi dan layanan monitoring |
| **Web & App Tier** | Nginx, Odoo 17.0, PostgreSQL 15 | Reverse proxy, aplikasi web ERP, dan database relasional |
| **Metrics** | Prometheus, Node Exporter, cAdvisor | Scraping metrik kesehatan host EC2 dan resource container |
| **Logging** | Loki & Promtail | Agregasi dan pengiriman log container/sistem secara terpusat |
| **Visualization** | Grafana | Dashboard pemantauan visual untuk metrik dan log |

---

## Project Structure

```text
.
├── main.tf                 # Definisi VPC, Subnets, Route Tables, IGW, & EC2 Instances
├── security_groups.tf      # Aturan firewall least-privilege antar-tier
├── iam.tf                  # IAM Roles & Instance Profiles untuk AWS SSM
├── variables.tf            # Deklarasi variabel konfigurasi
├── outputs.tf              # Output Public IP, Private IP, dan Instance ID
├── scripts/                # User-data scripts untuk bootstrapping Docker & layanan
│   ├── nginx_setup.sh
│   ├── app_setup.sh
│   └── monitoring_setup.sh
├── docs/                   # Diagram arsitektur dan screenshot dashboard
└── LICENSE
```
*(Sesuaikan nama file di atas dengan struktur folder lokal kamu)*

---

## Prerequisites

Sebelum menjalankan proyek ini, pastikan perangkat lokal kamu sudah memiliki:
* [Terraform](https://developer.hashicorp.com/terraform/downloads) (`>= 1.5.0`)
* [AWS CLI](https://aws.amazon.com/cli/) yang sudah terkonfigurasi (`aws configure`)
* [AWS Session Manager Plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html) untuk akses terminal dan *port forwarding*

---

## Deployment Guide

### 1. Clone Repository
```bash
git clone [https://github.com/](https://github.com/)<username-github-kamu>/<nama-repo>.git
cd <nama-repo>
```

### 2. Inisialisasi & Validasi Terraform
```bash
terraform init
terraform validate
terraform plan
```

### 3. Provision Infrastruktur
```bash
terraform apply -auto-approve
```
Catat `Instance ID` dan `Public IP` (Nginx) yang muncul di bagian output Terraform.

---

## Accessing & Verifying Services

### Akses Aplikasi Web (Odoo)
Buka browser dan akses melalui Elastic IP milik Nginx Reverse Proxy:
```text
http://<NGINX_ELASTIC_IP>
```

### Akses Dashboard Grafana (via SSM Port Forwarding)
Karena *Monitoring Node* berada di *private subnet*, gunakan *port forwarding* agar Grafana hanya bisa diakses dari `localhost`:
```bash
aws ssm start-session \
  --target <instance-id-monitoring> \
  --document-name AWS-StartPortForwardingSession \
  --parameters '{"portNumber":["3000"],"localPortNumber":["3000"]}'
```
Setelah terhubung, buka `http://localhost:3000` di browser.

### Verifikasi Observability
* **Metrics (Prometheus):** Cek status target (`Node Exporter` & `cAdvisor`) dari seluruh node pada menu *Status > Targets*.
* **Logs (Loki + Promtail):** Buka menu *Explore* di Grafana, pilih data source **Loki**, lalu jalankan query log container.

---

## Cleanup (Menghindari Biaya Idle)

Setelah selesai pengujian, hentikan instans atau hancurkan seluruh resource AWS dengan perintah:
```bash
terraform destroy -auto-approve
```

---

## Planned Improvements (v2)

* [ ] Integrasi **Amazon S3 Gateway Endpoint** untuk backup otomatis database PostgreSQL (`pg_dump`) secara privat tanpa melewati NAT Instance.
* [ ] Konfigurasi **Custom Domain & HTTPS (SSL/TLS)** menggunakan DuckDNS dan Let's Encrypt pada Nginx Reverse Proxy.
* [ ] Otomasi konfigurasi *post-provisioning* menggunakan **Ansible** agar perubahan file konfigurasi tidak hilang saat *rebuild*.

---

## Author

**Rizky Nazal Ardiansyah**  
*Cloud & Infrastructure Enthusiast*  
* GitHub: [@rizkynazalardiansyahtkj-create](https://github.com/rizkynazalardiansyahtkj-create)
* LinkedIn: [Rizky Nazal Ardiansyah](https://linkedin.com/in/<linkedin-kamu>)

## License

Proyek ini menggunakan lisensi yang tercantum pada file [LICENSE](./LICENSE).