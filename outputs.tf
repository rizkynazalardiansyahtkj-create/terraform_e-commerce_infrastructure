output "nginx_public_ip" {
  description = "Elastic IP for Nginx (Arah untuk route 53)"
  value       = aws_eip.nginx.public_ip
}

output "private_ips" {
  description = "Private IP for configuration Nginx Proxy_pass, prometheus, dan promtail"
  value = {
    nginx      = aws_instance.nginx.private_ip
    nat        = aws_instance.nat.private_ip
    app        = aws_instance.app.private_ip
    monitoring = aws_instance.monitoring.private_ip
  }
}

output "ssm_instance_ids" {
  description = "Instance ID untuk masuk lewat AWS session manager"
  value = {
    nginx      = aws_instance.nginx.id
    nat        = aws_instance.nat.id
    app        = aws_instance.app.id
    monitoring = aws_instance.monitoring.id
  }
}

output "s3_bucket_name" {
  value = aws_s3_bucket.backup.bucket
}