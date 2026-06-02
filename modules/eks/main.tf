# ==========================================
# EKS CLUSTER
# ==========================================

resource "aws_eks_cluster" "eks_cluster" {

  name = "${var.project_name}-eks-cluster"

  role_arn = var.eks_cluster_role_arn

  version = "1.33"

  vpc_config {

    subnet_ids = [var.private_app_subnet_az1_id, var.private_app_subnet_az2_id]

    endpoint_private_access = true
    endpoint_public_access  = true

    public_access_cidrs = [
      "0.0.0.0/0"
    ]
  }

  enabled_cluster_log_types = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"
  ]

  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }

  tags = {
    Name = "${var.project_name}-eks-cluster"
  }
}

# ==========================================
# EKS ACCESS ENTRY FOR ADMIN USER
# ==========================================

resource "aws_eks_access_entry" "shivam_admin" {

  cluster_name  = aws_eks_cluster.eks_cluster.name
  principal_arn = "arn:aws:iam::357980557262:user/shivam"
  type          = "STANDARD"
}

# ==========================================
# ADMIN POLICY ASSOCIATION
# ==========================================

resource "aws_eks_access_policy_association" "shivam_admin_policy" {

  cluster_name  = aws_eks_cluster.eks_cluster.name
  principal_arn = aws_eks_access_entry.shivam_admin.principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}
