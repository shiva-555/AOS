output "autoscaling_group_name" {
  value = aws_autoscaling_group.eks_asg.name
}

output "launch_template_id" {
  value = aws_launch_template.eks_node_launch_template.id
}
