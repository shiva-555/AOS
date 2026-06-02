output "alb_security_group_id" {
  value = aws_security_group.alb_security_group.id
}
output "ecs_security_group_id" {
  value = aws_security_group.ecs_security_group.id
}

output "backend_security_group_id" {
  value = aws_security_group.backend_security_group.id
}

output "rds_security_group_id" {
  value = aws_security_group.rds_security_group.id
}

output "eks_node_security_group_id" {
  value = aws_security_group.eks_node_security_group.id
}
