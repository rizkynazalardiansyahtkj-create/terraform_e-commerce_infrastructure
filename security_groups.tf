# Security Group Monitoring
resource "aws_security_group" "monitoring" {
  name        = "${var.project_name}-monitoring-sg"
  description = "SG untuk monitoring app"
  vpc_id      = aws_vpc.main.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-monitoring-sg" }
}

# Security Group Nginx (Public)
resource "aws_security_group" "nginx" {
  name        = "${var.project_name}-nginx-sg"
  description = "SG untuk Nginx Reverse Proxy di Public Subnet"
  vpc_id      = aws_vpc.main.id

  #Akses Http/Https dari user (lewat Internet)
  ingress {
    description = "Http From Internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Https From Internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  #Scrape Nginx Exporter (9113) & Node Exporter (9100) dari monitoring
  ingress {
    description     = "Nginx Exporter from Monitoring"
    from_port       = 9113
    to_port         = 9113
    protocol        = "tcp"
    security_groups = [aws_security_group.monitoring.id]
  }

  ingress {
    description     = "Node Exporter from Monitoring"
    from_port       = 9100
    to_port         = 9100
    protocol        = "tcp"
    security_groups = [aws_security_group.monitoring.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-nginx-sg" }
}

# security groups NAT Instance (public)
resource "aws_security_group" "nat" {
  name        = "${var.project_name}-nat-sg"
  description = "SG untuk NAT Instance"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "All Traffic from Private Subnet"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [var.private_subnet_cidr]
  }

  ingress {
    description     = "Node Exporter from Monitoring"
    from_port       = 9100
    to_port         = 9100
    protocol        = "tcp"
    security_groups = [aws_security_group.monitoring.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-nat-sg" }
}

# Security Groups App Server(Private)
resource "aws_security_group" "app" {
  name        = "${var.project_name}-app-sg"
  description = "SG untuk Frontend, Backend, Postgresql, Exporter "
  vpc_id      = aws_vpc.main.id

  # Buka Port berdasarkan Nginx SG
  dynamic "ingress" {
    for_each = var.app_ports
    content {
      description     = "App Port ${ingress.value} from Nginx"
      from_port       = ingress.value
      to_port         = ingress.value
      protocol        = "tcp"
      security_groups = [aws_security_group.nginx.id]
    }
  }

  # scrape Node Exporter (9100) & cAdvisor (8080) hanya dari monitoring
  ingress {
    description     = "Node Exporter from monitoring"
    from_port       = 9100
    to_port         = 9100
    protocol        = "tcp"
    security_groups = [aws_security_group.monitoring.id]
  }

  ingress {
    description     = "cAdvisor from monitoring"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.monitoring.id]
  }

  ingress {
    description     = "odoo"
    from_port       = 8069
    to_port         = 8069
    protocol        = "tcp"
    security_groups = [aws_security_group.nginx.id]
  }

  ingress {
    description     = "postgres"
    from_port       = 9187
    to_port         = 9187
    protocol        = "tcp"
    security_groups = [aws_security_group.monitoring.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-app-sg" }
}

# separate rules for Loki (3100) to avoid circular dependency between SG
resource "aws_security_group_rule" "Loki_from_nginx_and_app" {
  type                     = "ingress"
  description              = "Promtail push logs to Loki (3100) from App"
  from_port                = 3100
  to_port                  = 3100
  protocol                 = "tcp"
  security_group_id        = aws_security_group.monitoring.id
  source_security_group_id = aws_security_group.app.id
}

resource "aws_security_group_rule" "loki_from_nginx" {
  type                     = "ingress"
  description              = "promtail push logs to Loki (3100) from Nginx"
  from_port                = 3100
  to_port                  = 3100
  protocol                 = "tcp"
  security_group_id        = aws_security_group.monitoring.id
  source_security_group_id = aws_security_group.nginx.id
}