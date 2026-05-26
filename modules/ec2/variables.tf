variable "instances" {
  description = "Map of EC2 instances"

  type = map(object({
    subnet_id     = string
    instance_type = string
  }))
}

variable "security_group_id" {
  type = string
}

variable "key_name" {
  type = string
}
