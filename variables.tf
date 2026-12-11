variable "profile_name" {
  type    = string
  default = "[Value]" # Your AWS account ( Must Init your account first before Fill this variable
}

variable "project_name" {
  description = "Prefix name for all resource AWS"
  type        = string
  default     = "ecommerce-lab"
}

variable "aws_region" {
  description = "Region AWS"
  type        = string
  default     = "ap-southeast-1"
}

variable "avaibility_zones" {
  description = "Single AZ"
  type        = string
  default     = "ap-southeast-1a"
}

variable "vpc_cidr" {
  description = "CIDR block VPC"
  type        = string
  default     = "172.24.10.0/24"
}

variable "public_subnet_cidr" {
  description = "CIDR public subnet block"
  type        = string
  default     = "172.24.10.0/28"
}

variable "private_subnet_cidr" {
  description = "CIDR private subnet block"
  type        = string
  default     = "172.24.10.16/28"
}

#------------------------------------------------------InstanceType--------------------------------------------------------

variable "nginx_instance_type" {
  type    = string
  default = "t3.small"
}

variable "nat_instance_type" {
  type    = string
  default = "t3.micro"
}

variable "app_instance_type" {
  type    = string
  default = "t3.small"
}

variable "monitoring_instance_type" {
  type    = string
  default = "t3.small"
}

#----------------------------------------Port Frontend dan backend yang akan di reverse-----------------------------------

variable "app_ports" {
  description = "Port list container Backend and Frontend di server app"
  type        = list(number)
  default     = [3000, 8000]
}

variable "s3_retention_days" {
  description = "Waktu Simpan"
  type        = number
  default     = 30
}
