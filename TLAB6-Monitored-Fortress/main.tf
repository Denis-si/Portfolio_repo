provider "aws" {
  region = "us-east-1"
}

# The starter code includes data blocks for existing IAM roles:
# - data.aws_iam_role.flow_log_role
# - data.aws_iam_instance_profile.ssm_profile

# -----------------------------------------------------------------------------
# 1. THE PERIMETER (Networking)
# -----------------------------------------------------------------------------

resource "aws_vpc" "titan_prod_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true

  tags = {
    Name = "Titan-Prod-VPC"
  }
}

resource "aws_subnet" "public_subnet" {
  vpc_id                  = aws_vpc.titan_prod_vpc.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true

  tags = {
    Name = "Titan-Public-Subnet"
  }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.titan_prod_vpc.id

  tags = {
    Name = "Titan-IGW"
  }
}

resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.titan_prod_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "Titan-Public-RT"
  }
}

resource "aws_route_table_association" "public_assoc" {
  subnet_id      = aws_subnet.public_subnet.id
  route_table_id = aws_route_table.public_rt.id
}

# -----------------------------------------------------------------------------
# 2. THE WIRETAP (CloudWatch & VPC Flow Logs)
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_log_group" "titan_vpc_logs" {
  name              = "/tkh/titan-prod-vpc-logs"
  retention_in_days = 1
}

resource "aws_flow_log" "titan_flow_log" {
  iam_role_arn    = aws_iam_role.flow_log_role.arn
  log_destination = aws_cloudwatch_log_group.titan_vpc_logs.arn
  traffic_type    = "ALL"
  vpc_id          = aws_vpc.titan_prod_vpc.id
}

# -----------------------------------------------------------------------------
# 3. ZERO TRUST COMPUTE (Zero Ingress Security Group & Instance)
# -----------------------------------------------------------------------------

resource "aws_security_group" "zero_trust_sg" {
  name        = "titan-zero-trust-sg"
  description = "Zero ingress rules. Full outbound access."
  vpc_id      = aws_vpc.titan_prod_vpc.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "Titan-ZeroTrust-SG"
  }
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_instance" "zero_trust_ec2" {
  ami                  = data.aws_ami.ubuntu.id
  instance_type        = "t2.micro"
  subnet_id            = aws_subnet.public_subnet.id
  vpc_security_group_ids = [aws_security_group.zero_trust_sg.id]
  iam_instance_profile = aws_iam_instance_profile.ssm_profile.name

  tags = {
    Name = "Titan-Monitored-Fortress-EC2"
  }
}
