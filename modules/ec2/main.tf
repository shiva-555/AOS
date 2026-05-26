# we are using here data source to Fetch latest Ubuntu AMI

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name = "name"

    values = [
      "ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"
    ]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# locals

locals {
  common_tags = {
    Team        = "DevOps"
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}

# reusable ec2 instance resource

resource "aws_instance" "ec2" {
  for_each = var.instances

  ami                    = data.aws_ami.ubuntu.id
  instance_type          = each.value.instance_type
  subnet_id              = each.value.subnet_id
  vpc_security_group_ids = [var.security_group_id]

  associate_public_ip_address = false
  key_name                    = var.key_name

  user_data = file("${path.module}/install.sh")

  root_block_device {
    volume_size = 25
    volume_type = "gp3"
    encrypted   = true
  }

  tags = merge(local.common_tags, {
    Name = each.key
  })
}
