variable "vpc_id" {}
variable "vpc_cidr" {
  type = string
}

variable "eks_cluster_security_group_id" {
  description = "EKS cluster security group id"
  type        = string
}

