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


# EKS Cluster
module "eks" {

  source = "../modules/eks"

  project_name = var.project_name

  eks_cluster_role_arn = module.iam.eks_cluster_role_arn

  private_app_subnet_az1_id = module.vpc.private_app_subnet_az1_id

  private_app_subnet_az2_id = module.vpc.private_app_subnet_az2_id

  vpc_id = module.vpc.vpc_id
}


module "security_groups" {
  source                        = "../modules/security-groups"
  vpc_id                        = module.vpc.vpc_id
  vpc_cidr                      = var.vpc_cidr
  eks_cluster_security_group_id = module.eks.eks_cluster_security_group_id
}


# ==========================================
# EKS SELF MANAGED NODE GROUP
# ==========================================

module "eks_node_group" {

  source = "../modules/eks-node-group"

  project_name = var.project_name

  cluster_name = module.eks.eks_cluster_name

  eks_cluster_endpoint = module.eks.eks_cluster_endpoint

  eks_cluster_ca = module.eks.eks_cluster_certificate_authority_data

  eks_node_instance_profile_name = module.iam.eks_node_instance_profile_name

  private_app_subnet_az1_id = module.vpc.private_app_subnet_az1_id
  private_app_subnet_az2_id = module.vpc.private_app_subnet_az2_id

  node_security_group_id = module.security_groups.eks_node_security_group_id

  eks_version = "1.33"

  key_name = "terraform-key"

  instance_type = "t3.medium"

  desired_capacity = 2
  min_size         = 2
  max_size         = 4
}


resource "aws_eks_access_entry" "eks_node_access" {

  cluster_name = module.eks.eks_cluster_name

  principal_arn = module.iam.eks_node_group_role_arn

  type = "EC2_LINUX"
}


