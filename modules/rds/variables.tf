variable "project_name" {}

variable "private_data_subnet_az1_id" {}

variable "private_data_subnet_az2_id" {}

variable "rds_security_group_id" {}

variable "db_name" {}

variable "db_username" {}

variable "db_password" {
  sensitive = true
}
