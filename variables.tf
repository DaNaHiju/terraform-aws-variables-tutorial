# variables.tf

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr_block" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "instance_count" {
  description = "Number of EC2 instances to provision."
  type        = number
  default     = 2
}

variable "enable_vpn_gateway" {
  description = "Enable a VPN gateway in your VPC."
  type        = bool
  default     = false
}

variable "public_subnet_count" {
  description = "Number of public subnets."
  type        = number
  default     = 2
}

variable "private_subnet_count" {
  description = "Number of private subnets."
  type        = number
  default     = 2
}

variable "public_subnet_cidr_blocks" {
  description = "Available CIDR blocks for public subnets."
  type        = list(string)
  default = [
    "10.0.1.0/24", "10.0.2.0/24",
    "10.0.3.0/24", "10.0.4.0/24"
  ]
}

variable "private_subnet_cidr_blocks" {
  description = "Available CIDR blocks for private subnets."
  type        = list(string)
  default = [
    "10.0.101.0/24", "10.0.102.0/24",
    "10.0.103.0/24", "10.0.104.0/24"
  ]
}

variable "resource_tags" {
  description = "Tags to apply to all resources."
  type        = map(string)
  default = {
    project     = "project-alpha"
    environment = "dev"
    owner       = "me@example.com"
  }
}

variable "ec2_instance_type" {
  description = "AWS EC2 instance type to deploy."
  type        = string
  default     = "t3.micro"

  validation {
    condition     = contains(["t3.micro", "t3.nano"], var.ec2_instance_type)
    error_message = "Error: instance_type must be t3.micro or t3.nano (Free Tier only)."
  }
}
