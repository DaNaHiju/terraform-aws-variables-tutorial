terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# ─── LOCALS (DRY TAGS) ────────────────────────────────────
locals {
  common_tags = merge(var.resource_tags, {
    Environment = var.resource_tags["environment"]
  })
}

# ─── DATA ────────────────────────────────────────────────
data "aws_availability_zones" "available" {
  state = "available"
}

# ─── VPC ─────────────────────────────────────────────────
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr_block
  enable_dns_hostnames = true
  tags                 = merge(local.common_tags, { Name = "project-alpha-dev" })
}

# ─── VPN GATEWAY (Conditional) ────────────────────────────
resource "aws_vpn_gateway" "main" {
  count  = var.enable_vpn_gateway ? 1 : 0
  vpc_id = aws_vpc.main.id
  tags   = merge(local.common_tags, { Name = "project-alpha-dev-vpn-gw" })
}

# ─── INTERNET GATEWAY ────────────────────────────────────
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
  tags   = merge(local.common_tags, { Name = "project-alpha-dev-igw" })
}

# ─── PUBLIC SUBNETS ──────────────────────────────────────
resource "aws_subnet" "public" {
  count                   = var.public_subnet_count
  vpc_id                  = aws_vpc.main.id
  cidr_block              = slice(var.public_subnet_cidr_blocks, 0, var.public_subnet_count)[count.index]
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = true
  tags                    = merge(local.common_tags, { Name = "project-alpha-dev-public-${count.index}" })
}

# ─── PRIVATE SUBNETS ─────────────────────────────────────
resource "aws_subnet" "private" {
  count             = var.private_subnet_count
  vpc_id            = aws_vpc.main.id
  cidr_block        = slice(var.private_subnet_cidr_blocks, 0, var.private_subnet_count)[count.index]
  availability_zone = data.aws_availability_zones.available.names[count.index]
  tags              = merge(local.common_tags, { Name = "project-alpha-dev-private-${count.index}" })
}

# ─── NAT GATEWAY ────────────────────────────────────────
resource "aws_eip" "nat" {
  domain = "vpc"
  tags   = merge(local.common_tags, { Name = "project-alpha-dev-nat-eip" })
}

resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id
  tags          = merge(local.common_tags, { Name = "project-alpha-dev-nat" })
  depends_on    = [aws_internet_gateway.main]
}

# ─── ROUTE TABLES ────────────────────────────────────────
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }
  tags = merge(local.common_tags, { Name = "project-alpha-dev-public-rt" })
}

resource "aws_route_table_association" "public" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.main.id
  }
  tags = merge(local.common_tags, { Name = "project-alpha-dev-private-rt" })
}

resource "aws_route_table_association" "private" {
  count          = length(aws_subnet.private)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}

# ─── SECURITY GROUPS ─────────────────────────────────────
resource "aws_security_group" "alb" {
  name   = "project-alpha-dev-alb-sg"
  vpc_id = aws_vpc.main.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = merge(local.common_tags, { Name = "project-alpha-dev-alb-sg" })
}

resource "aws_security_group" "ec2" {
  name   = "project-alpha-dev-ec2-sg"
  vpc_id = aws_vpc.main.id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = merge(local.common_tags, { Name = "project-alpha-dev-ec2-sg" })
}

# ─── EC2 INSTANCES ───────────────────────────────────────
resource "aws_instance" "web" {
  count = var.instance_count
  ami   = "ami-0c02fb55956c7d316"
  #instance_type = "t3.micro"
  instance_type          = var.ec2_instance_type
  subnet_id              = aws_subnet.private[count.index].id
  vpc_security_group_ids = [aws_security_group.ec2.id]


  user_data = <<-EOF
    #!/bin/bash
    yum update -y
    yum install -y httpd
    systemctl start httpd
    systemctl enable httpd
    echo "<h1>Hello from instance ${count.index} - project-alpha - dev</h1>" > /var/www/html/index.html
  EOF

  tags = merge(local.common_tags, { Name = "project-alpha-dev-web-${count.index}" })
}

# ─── ALB ─────────────────────────────────────────────────
resource "aws_lb" "main" {
  name               = "project-alpha-dev-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = aws_subnet.public[*].id
  tags               = merge(local.common_tags, { Name = "project-alpha-dev-alb" })
}

# ─── TARGET GROUP & LISTENER ──────────────────────────────
resource "aws_lb_target_group" "web" {
  name     = "project-alpha-dev-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  health_check {
    path                = "/"
    healthy_threshold   = 2
    unhealthy_threshold = 2
    interval            = 15
  }
  tags = local.common_tags
}

resource "aws_lb_target_group_attachment" "web" {
  count            = var.instance_count
  target_group_arn = aws_lb_target_group.web.arn
  target_id        = aws_instance.web[count.index].id
  port             = 80
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }
}
