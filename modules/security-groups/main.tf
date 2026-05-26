#locals 

locals {
  common_tags = {
    Team    = "DevOps"
    Purpose = "sg"
  }
}

# dynamic blocks for frontend app
variable "ingress_ports" {
  type    = list(number)
  default = [80, 443]
}

# dynamic blocks for backend app
variable "ingress_ports_back" {
  type    = list(number)
  default = [3000]
}

# we can create the variable for the egress as well but there is only one port so we didnot created the dynamic block for this but in future if it is require we can create


# create security group for the application load balancer
resource "aws_security_group" "alb_security_group" {
  name        = "alb security group"
  description = "enable http/https access on port 80/443"
  vpc_id      = var.vpc_id

  #dynamic block
  dynamic "ingress" {
    for_each = var.ingress_ports
    content {
      description = "http access"
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  # this block is usefull when you want to manually open the port without using dynamic block


  # ingress {
  #   description = "http access"
  #   from_port   = 80
  #   to_port     = 80
  #   protocol    = "tcp"
  #   cidr_blocks = ["0.0.0.0/0"]
  # }

  # ingress {
  #   description = "https access"
  #   from_port   = 443
  #   to_port     = 443
  #   protocol    = "tcp"
  #   cidr_blocks = ["0.0.0.0/0"]
  # }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = -1
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "alb security group"
    # Team    = "DevOps"
    # Purpose = "sg"
  })
}

# create security group for the frontend ec2

resource "aws_security_group" "ecs_security_group" {
  name        = "ecs security group"
  description = "enable http/https access on port 80/443 via alb sg"
  vpc_id      = var.vpc_id

  dynamic "ingress" {
    for_each = var.ingress_ports
    content {
      description     = "http access"
      from_port       = ingress.value
      to_port         = ingress.value
      protocol        = "tcp"
      security_groups = [aws_security_group.alb_security_group.id]
    }
  }

  # this block is usefull when you manually want to open the port without using dynamic block 


  # ingress {
  #   description     = "http access"
  #   from_port       = 80
  #   to_port         = 80
  #   protocol        = "tcp"
  #   security_groups = [aws_security_group.alb_security_group.id]
  # }

  # ingress {
  #   description     = "https access"
  #   from_port       = 443
  #   to_port         = 443
  #   protocol        = "tcp"
  #   security_groups = [aws_security_group.alb_security_group.id]
  # }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = -1
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "ecs security group"
    # Team    = "DevOps"
    # Purpose = "sg"

  })
}

# create security group for the backend ec2

resource "aws_security_group" "backend_security_group" {
  name        = "backend security group"
  description = "allow backend access from frontend only"
  vpc_id      = var.vpc_id

  dynamic "ingress" {
    for_each = var.ingress_ports_back
    content {
      description = "backend access"
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"

      # only frontend ec2 can access backend
      security_groups = [aws_security_group.ecs_security_group.id]
    }
  }

  # this block is usefull when you manually want to open the port without using dynamic block 


  # ingress {
  #   description     = "backend access"
  #   from_port       = 3000
  #   to_port         = 3000
  #   protocol        = "tcp"
  #   security_groups = [aws_security_group.frontend_security_group.id]
  # }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = -1
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "backend security group"
    # Team    = "DevOps"
    # Purpose = "sg"

  })
}

# create security group for the rds and access to the rds from backend server only

# create security group for rds

resource "aws_security_group" "rds_security_group" {
  name        = "rds security group"
  description = "allow mysql access from backend ec2 only"
  vpc_id      = var.vpc_id

  ingress {
    description = "mysql access from backend"

    from_port = 3306
    to_port   = 3306
    protocol  = "tcp"

    security_groups = [
      aws_security_group.backend_security_group.id
    ]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = -1
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "rds security group"
  })
}


