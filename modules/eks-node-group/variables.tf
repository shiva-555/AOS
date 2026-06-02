variable "project_name" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "eks_cluster_endpoint" {
  type = string
}

variable "eks_cluster_ca" {
  type = string
}

variable "eks_version" {
  type = string
}

variable "key_name" {
  type = string
}

variable "node_security_group_id" {
  type = string
}

variable "eks_node_instance_profile_name" {
  type = string
}

variable "private_app_subnet_az1_id" {
  type = string
}

variable "private_app_subnet_az2_id" {
  type = string
}

variable "instance_type" {
  type    = string
  default = "t3.medium"
}

variable "desired_capacity" {
  type    = number
  default = 2
}

variable "min_size" {
  type    = number
  default = 2
}

variable "max_size" {
  type    = number
  default = 4
}
