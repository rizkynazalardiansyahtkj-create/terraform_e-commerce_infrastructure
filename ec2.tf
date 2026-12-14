# Nat Instance Public
resource "aws_instance" "nat" {
  ami                         = data.aws_ssm_parameter.al2023_ami.value
  instance_type               = var.nat_instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.nat.id]
  iam_instance_profile        = aws_iam_instance_profile.ec2_profile.name
  source_dest_check           = false
  associate_public_ip_address = true

  user_data = file("${path.module}/user_data/nat_setup.sh")

  credit_specification {
    cpu_credits = "standard"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
  }

  tags = {
    Name = "${var.project_name}-nat-instance"
  }
}

# 2. Nginx Instance (Public Subnet) + Elastic IP
resource "aws_instance" "nginx" {
  ami                    = data.aws_ssm_parameter.al2023_ami.value
  instance_type          = var.nginx_instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.nginx.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2_profile.name

  user_data = templatefile("${path.module}/user_data/install_nginx.sh", {
    app_server_ip = aws_instance.app.private_ip
    monitoring_ip = "172.24.10.23"
  })

  credit_specification {
    cpu_credits = "standard"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 15
  }

  tags = {
    Name = "${var.project_name}-nginx"
  }
}

resource "aws_eip" "nginx" {
  instance = aws_instance.nginx.id
  domain   = "vpc"

  tags = {
    Name = "${var.project_name}-nginx-eip"
  }
}

# 3. App Instance - Frontend, Backend, PostgreSQL (Private Subnet)
resource "aws_instance" "app" {
  ami                    = data.aws_ssm_parameter.al2023_ami.value
  instance_type          = var.app_instance_type
  subnet_id              = aws_subnet.private.id
  private_ip             = "172.24.10.22"
  vpc_security_group_ids = [aws_security_group.app.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2_profile.name

  user_data = templatefile("${path.module}/user_data/install_odoo.sh", {
    monitoring_ip = "172.24.10.23"
  })

  # make sure NAT route is ready before private instance boot
  depends_on = [
    aws_route.private_nat,
    aws_route_table_association.private
  ]

  credit_specification {
    cpu_credits = "standard"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 30
  }

  tags = {
    Name = "${var.project_name}-app-server"
  }
}
# 4. Monitoring Instance - Prometheus, Loki, Grafana, AlertManager (Private Subnet)
resource "aws_instance" "monitoring" {
  ami                    = data.aws_ssm_parameter.al2023_ami.value
  instance_type          = var.monitoring_instance_type
  subnet_id              = aws_subnet.private.id
  private_ip             = "172.24.10.23"
  vpc_security_group_ids = [aws_security_group.monitoring.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2_profile.name

  user_data = templatefile("${path.module}/user_data/install_monitoring.sh", {
    app_server_ip = aws_instance.app.private_ip
    nginx_ip      = aws_instance.nginx.private_ip
  })

  depends_on = [
    aws_route.private_nat,
    aws_route_table_association.private
  ]

  credit_specification {
    cpu_credits = "standard"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
  }

  tags = {
    Name = "${var.project_name}-monitoring"
  }
}