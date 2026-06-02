
# ==========================================
# LOCALS
# ==========================================

locals {
  common_tags = {
    Team    = "DevOps"
    Purpose = "sg"
  }
}

# ==========================================
# VARIABLES
# ==========================================

variable "ingress_ports" {
  type    = list(number)
  default = [80, 443]
}

variable "ingress_ports_back" {
  type    = list(number)
  default = [3000]
}

# ==========================================
# ALB SECURITY GROUP
# ==========================================

resource "aws_security_group" "alb_security_group" {

  name        = "alb security group"
  description = "enable http/https access on port 80/443"
  vpc_id      = var.vpc_id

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

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = -1
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "alb security group"
  })
}

# ==========================================
# ECS SECURITY GROUP
# ==========================================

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

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = -1
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "ecs security group"
  })
}

# ==========================================
# BACKEND SECURITY GROUP
# ==========================================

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

      security_groups = [
        aws_security_group.ecs_security_group.id
      ]
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = -1
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "backend security group"
  })
}

# ==========================================
# RDS SECURITY GROUP
# ==========================================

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

# ==========================================
# EKS NODE SECURITY GROUP
# ==========================================

resource "aws_security_group" "eks_node_security_group" {

  name        = "eks-node-security-group"
  description = "security group for eks worker nodes"
  vpc_id      = var.vpc_id

  # Node to node communication
  ingress {
    description = "allow node to node communication"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  # EKS control plane -> kubelet
  ingress {
    description     = "allow kubelet from eks cluster"
    from_port       = 10250
    to_port         = 10250
    protocol        = "tcp"
    security_groups = [var.eks_cluster_security_group_id]
  }

  # EKS control plane -> worker node HTTPS
  ingress {
    description     = "allow eks control plane https"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [var.eks_cluster_security_group_id]
  }

  # DNS TCP between worker nodes
  ingress {
    description = "allow dns tcp"
    from_port   = 53
    to_port     = 53
    protocol    = "tcp"
    self        = true
  }

  # DNS UDP between worker nodes
  ingress {
    description = "allow dns udp"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    self        = true
  }

  # Outbound access
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "eks-node-security-group"
  })
}

# ==========================================
# EKS CONTROL PLANE <-> WORKER NODE RULES
# ==========================================

# Worker nodes -> EKS control plane HTTPS (CRITICAL)
resource "aws_security_group_rule" "eks_worker_to_controlplane_https" {

  type        = "ingress"
  description = "Allow worker nodes to communicate with EKS API server"

  from_port = 443
  to_port   = 443
  protocol  = "tcp"

  security_group_id        = var.eks_cluster_security_group_id
  source_security_group_id = aws_security_group.eks_node_security_group.id
}

# EKS control plane -> worker kubelet
resource "aws_security_group_rule" "eks_controlplane_to_worker_kubelet" {

  type        = "egress"
  description = "Allow EKS control plane to communicate with worker kubelet"

  from_port = 10250
  to_port   = 10250
  protocol  = "tcp"

  security_group_id        = var.eks_cluster_security_group_id
  source_security_group_id = aws_security_group.eks_node_security_group.id
}

