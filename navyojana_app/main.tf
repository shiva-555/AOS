# configuration of aws provider 

provider "aws" {
  region  = var.region
  profile = "terraform-user"
}

# create the vpc

module "vpc" {
  source                       = "../modules/vpc"
  region                       = var.region
  project_name                 = var.project_name
  vpc_cidr                     = var.vpc_cidr
  public_subnet_az1_cidr       = var.public_subnet_az1_cidr
  public_subnet_az2_cidr       = var.public_subnet_az2_cidr
  private_app_subnet_az1_cidr  = var.private_app_subnet_az1_cidr
  private_app_subnet_az2_cidr  = var.private_app_subnet_az2_cidr
  private_data_subnet_az1_cidr = var.private_data_subnet_az1_cidr
  private_data_subnet_az2_cidr = var.private_data_subnet_az2_cidr
}

# create the nat-gateway

module "nat_gateway" {
  source                     = "../modules/nat-gateway"
  public_subnet_az1_id       = module.vpc.public_subnet_az1_id
  internet_gateway           = module.vpc.internet_gateway
  public_subnet_az2_id       = module.vpc.public_subnet_az2_id
  vpc_id                     = module.vpc.vpc_id
  private_app_subnet_az1_id  = module.vpc.private_app_subnet_az1_id
  private_data_subnet_az1_id = module.vpc.private_data_subnet_az1_id
  private_app_subnet_az2_id  = module.vpc.private_app_subnet_az2_id
  private_data_subnet_az2_id = module.vpc.private_data_subnet_az2_id
}

module "security_groups" {
  source = "../modules/security-groups"
  vpc_id = module.vpc.vpc_id
}


module "frontend_ec2" {
  source = "../modules/ec2"
  instances = {
    frontend-1 = {
      subnet_id     = module.vpc.private_app_subnet_az1_id
      instance_type = "t3.micro"
    }

    frontend-2 = {
      subnet_id     = module.vpc.private_app_subnet_az2_id
      instance_type = "t3.micro"
    }
  }

  security_group_id = module.security_groups.ecs_security_group_id
  key_name          = var.key_name
}


module "backend_ec2" {
  source = "../modules/ec2"

  instances = {
    backend-1 = {
      subnet_id     = module.vpc.private_app_subnet_az1_id
      instance_type = "t3.micro"
    }

    backend-2 = {
      subnet_id     = module.vpc.private_app_subnet_az2_id
      instance_type = "t3.micro"
    }
  }

  security_group_id = module.security_groups.backend_security_group_id
  key_name          = var.key_name
}

module "application_load_balancer" {
  source                = "../modules/alb"
  project_name          = module.vpc.project_name
  alb_security_group_id = module.security_groups.alb_security_group_id
  public_subnet_az1_id  = module.vpc.public_subnet_az1_id
  public_subnet_az2_id  = module.vpc.public_subnet_az2_id
  vpc_id                = module.vpc.vpc_id
  instance_ids          = module.frontend_ec2.instance_ids
}


# rds 

module "rds" {

  source = "../modules/rds"

  project_name = var.project_name

  private_data_subnet_az1_id = module.vpc.private_data_subnet_az1_id

  private_data_subnet_az2_id = module.vpc.private_data_subnet_az2_id

  rds_security_group_id = module.security_groups.rds_security_group_id

  db_name     = "school"
  db_username = "root"

  db_password = var.db_password
}


# IAM for the EKS

module "iam" {
  source = "../modules/iam"

  project_name = var.project_name
}
