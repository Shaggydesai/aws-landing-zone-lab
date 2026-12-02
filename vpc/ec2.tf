data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

resource "aws_security_group" "app" {
  name        = "learn-app-sg"
  description = "App instance - no inbound at all"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "learn-app-sg"
  }
}

resource "aws_vpc_security_group_egress_rule" "https_out" {
  security_group_id = aws_security_group.app.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  description       = "HTTPS to AWS APIs"
}


resource "aws_instance" "app" {
  # checkov:skip=CKV_AWS_135: t3 instances are EBS-optimized by default and cannot be disabled
  # checkov:skip=CKV_AWS_126: detailed monitoring not needed for a non-production learning instance

  ami                    = data.aws_ami.al2023.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.private_1a.id
  vpc_security_group_ids = [aws_security_group.app.id]
  iam_instance_profile   = aws_iam_instance_profile.ssm.name

  metadata_options {
    http_tokens = "required"
  }

  tags = {
    Name = "learn-app"
  }

  root_block_device {
    encrypted = true
  }
}
