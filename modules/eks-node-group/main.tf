
# ==========================================
# GET LATEST EKS OPTIMIZED AMI
# ==========================================

data "aws_ssm_parameter" "eks_ami" {
  name = "/aws/service/eks/optimized-ami/${var.eks_version}/amazon-linux-2023/x86_64/standard/recommended/image_id"
}

# ==========================================
# LAUNCH TEMPLATE
# ==========================================

resource "aws_launch_template" "eks_node_launch_template" {

  name_prefix = "${var.project_name}-eks-node-template-"

  image_id      = data.aws_ssm_parameter.eks_ami.value
  instance_type = var.instance_type
  key_name      = var.key_name

  # ==========================================
  # FIXED NETWORK CONFIGURATION
  # ==========================================

  network_interfaces {

    associate_public_ip_address = false

    security_groups = [
      var.node_security_group_id
    ]
  }

  # ==========================================
  # IAM INSTANCE PROFILE
  # ==========================================

  iam_instance_profile {
    name = var.eks_node_instance_profile_name
  }

  # ==========================================
  # ROOT VOLUME
  # ==========================================

  block_device_mappings {
    device_name = "/dev/sda1"

    ebs {
      volume_size           = 30
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  # ==========================================
  # IMDSv2
  # ==========================================

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  # ==========================================
  # DETAILED MONITORING
  # ==========================================

  monitoring {
    enabled = true
  }

  # ==========================================
  # EKS BOOTSTRAP USER DATA
  # ==========================================

  user_data = base64encode(templatefile("${path.module}/userdata.sh", {
    cluster_name     = var.cluster_name
    cluster_endpoint = var.eks_cluster_endpoint
    cluster_ca       = var.eks_cluster_ca
  }))

  # ==========================================
  # INSTANCE TAGS
  # ==========================================

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name        = "${var.project_name}-eks-worker-node"
      Environment = "dev"
      ManagedBy   = "Terraform"
      Team        = "DevOps"
    }
  }

  update_default_version = true

  tags = {
    Name = "${var.project_name}-launch-template"
  }
}

# ==========================================
# AUTO SCALING GROUP
# ==========================================

resource "aws_autoscaling_group" "eks_asg" {

  name = "${var.project_name}-eks-asg"

  desired_capacity = var.desired_capacity
  min_size         = var.min_size
  max_size         = var.max_size

  vpc_zone_identifier = [
    var.private_app_subnet_az1_id,
    var.private_app_subnet_az2_id
  ]

  launch_template {
    id      = aws_launch_template.eks_node_launch_template.id
    version = "$Latest"
  }

  health_check_type         = "EC2"
  health_check_grace_period = 300

  force_delete = true

  termination_policies = ["OldestInstance"]

  # ==========================================
  # EKS CLUSTER DISCOVERY TAG
  # ==========================================

  tag {
    key                 = "kubernetes.io/cluster/${var.cluster_name}"
    value               = "owned"
    propagate_at_launch = true
  }

  # ==========================================
  # CLUSTER AUTOSCALER TAGS
  # ==========================================

  tag {
    key                 = "k8s.io/cluster-autoscaler/enabled"
    value               = "true"
    propagate_at_launch = true
  }

  tag {
    key                 = "k8s.io/cluster-autoscaler/${var.cluster_name}"
    value               = "owned"
    propagate_at_launch = true
  }

  # ==========================================
  # GENERAL TAGS
  # ==========================================

  tag {
    key                 = "Environment"
    value               = "dev"
    propagate_at_launch = true
  }

  tag {
    key                 = "ManagedBy"
    value               = "Terraform"
    propagate_at_launch = true
  }

  tag {
    key                 = "Team"
    value               = "DevOps"
    propagate_at_launch = true
  }
}

