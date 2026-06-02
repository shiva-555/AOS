output "eks_cluster_role_arn" {
  value = aws_iam_role.eks_cluster_role.arn
}

output "eks_node_group_role_arn" {
  value = aws_iam_role.eks_node_group_role.arn
}

output "eks_node_instance_profile_name" {
  value = aws_iam_instance_profile.eks_node_instance_profile.name
}
