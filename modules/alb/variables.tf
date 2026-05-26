variable "project_name" {}
variable "alb_security_group_id" {}
variable "public_subnet_az1_id" {}
variable "public_subnet_az2_id" {}
variable "vpc_id" {}
variable "instance_ids" {
  description = "EC2 instance IDs for target group attachment"
  type        = map(string)
}
