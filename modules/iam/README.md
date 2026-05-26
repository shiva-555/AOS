# IAM Module for Amazon EKS

## Overview

This Terraform module provisions the IAM resources required for an Amazon EKS cluster and its worker nodes.

The module follows a modular and production-oriented approach by separating IAM configurations from the EKS infrastructure module.

This design improves:

- Reusability
- Maintainability
- Scalability
- Separation of concerns
- Security management

The IAM module is responsible for creating:

1. IAM Role for EKS Cluster Control Plane
2. IAM Role for EKS Worker Nodes (Managed Node Group)
3. IAM Policy Attachments for cluster operations and networking

---

# Why Separate IAM Module?

In production environments, infrastructure is generally broken into multiple reusable modules.

Instead of embedding IAM directly inside the EKS module, IAM resources are managed independently.

### Benefits

- Easier debugging
- Better permission management
- Reusable across multiple EKS clusters
- Cleaner Terraform structure
- Easier policy auditing

Project Structure:

```text
modules/
│── vpc/
│── nat-gateway/
│── security-groups/
│── ec2/
│── alb/
│── rds/
│── iam/
│── eks/
```

Dependency Flow:

```text
IAM Module
     ↓
EKS Module
     ↓
Managed Node Group
     ↓
Kubernetes Workloads
     ↓
AWS Load Balancer Controller
```

The EKS module consumes IAM Role ARNs generated from this module.

---

# Resources Created

This module provisions the following resources.

---

## 1. EKS Cluster IAM Role

Terraform Resource:

```hcl
resource "aws_iam_role" "eks_cluster_role"
```

### Purpose

This IAM role is assumed by the Amazon EKS Control Plane.

The Kubernetes control plane runs as a managed AWS service and requires permissions to manage cluster resources.

Without this role:

- EKS cluster creation fails
- Kubernetes API server cannot manage AWS integrations
- Networking resources cannot be provisioned

---

### Trust Relationship

The role is assumed by:

```json
eks.amazonaws.com
```

This means:

```text
Amazon EKS Service
        ↓
Assumes IAM Role
        ↓
Performs Cluster Operations
```

---

### Policies Attached

#### 1. AmazonEKSClusterPolicy

Terraform Resource:

```hcl
resource "aws_iam_role_policy_attachment" "eks_cluster_policy"
```

Purpose:

Provides permissions required by the EKS control plane.

Responsibilities include:

- Managing Kubernetes cluster lifecycle
- Interacting with EC2
- Managing networking
- Monitoring cluster state

Flow:

```text
EKS Control Plane
        ↓
Uses Cluster IAM Role
        ↓
AmazonEKSClusterPolicy
        ↓
Can manage cluster resources
```

---

#### 2. AmazonEKSVPCResourceController

Terraform Resource:

```hcl
resource "aws_iam_role_policy_attachment" "eks_vpc_resource_controller"
```

Purpose:

Allows EKS to manage VPC networking resources.

Responsibilities:

- Manage Elastic Network Interfaces (ENI)
- Handle pod networking
- Allocate IP addresses

Why required?

Kubernetes pods in AWS receive VPC IPs through the AWS VPC CNI plugin.

Flow:

```text
Pod Created
      ↓
AWS VPC CNI
      ↓
ENI Allocation
      ↓
AmazonEKSVPCResourceController
```

Without this policy:

Pods may fail to get IP addresses.

---

## 2. EKS Node Group IAM Role

Terraform Resource:

```hcl
resource "aws_iam_role" "eks_node_group_role"
```

### Purpose

This IAM role is attached to worker nodes (EC2 instances) inside EKS.

Worker nodes require permissions to:

- Join the cluster
- Communicate with control plane
- Pull container images
- Configure networking

Without this role:

- Nodes cannot register to EKS
- Pods cannot be scheduled
- Images cannot be pulled

---

### Trust Relationship

The role is assumed by:

```json
ec2.amazonaws.com
```

Meaning:

```text
EC2 Worker Node
       ↓
Assumes IAM Role
       ↓
Gets AWS Permissions
```

---

### Policies Attached

#### 1. AmazonEKSWorkerNodePolicy

Terraform Resource:

```hcl
resource "aws_iam_role_policy_attachment" "eks_worker_node_policy"
```

Purpose:

Allows EC2 worker nodes to join the EKS cluster.

Responsibilities:

- Node registration
- Cluster communication
- Kubernetes API access

Flow:

```text
EC2 Worker Node
        ↓
Registers with Cluster
        ↓
AmazonEKSWorkerNodePolicy
```

Without this policy:

Nodes remain in:

```text
NotReady
```

---

#### 2. AmazonEKS_CNI_Policy

Terraform Resource:

```hcl
resource "aws_iam_role_policy_attachment" "eks_cni_policy"
```

Purpose:

Provides networking permissions for Kubernetes pods.

Responsibilities:

- Assign pod IPs
- Attach ENIs
- Configure VPC networking

Flow:

```text
Pod Created
      ↓
CNI Plugin
      ↓
Gets VPC IP
```

Without this:

Pods cannot communicate.

---

#### 3. AmazonEC2ContainerRegistryReadOnly

Terraform Resource:

```hcl
resource "aws_iam_role_policy_attachment" "ecr_read_only"
```

Purpose:

Allows worker nodes to pull Docker images from Amazon ECR.

Example:

```text
Node pulls image:
account-id.dkr.ecr.amazonaws.com/app:v1
```

Without this policy:

Pods fail with:

```text
ImagePullBackOff
```

---

# Inputs

| Variable     | Description                          | Type   |
| ------------ | ------------------------------------ | ------ |
| project_name | Prefix used for naming IAM resources | string |

Example:

```hcl
project_name = "navyojana"
```

Generated names:

```text
navyojana-eks-cluster-role
navyojana-eks-node-group-role
```

---

# Outputs

This module exports IAM role ARNs for use in the EKS module.

| Output                  | Description              |
| ----------------------- | ------------------------ |
| eks_cluster_role_arn    | ARN for EKS Cluster Role |
| eks_node_group_role_arn | ARN for Worker Node Role |

Example usage:

```hcl
module "eks" {

  source = "../modules/eks"

  cluster_role_arn =
    module.iam.eks_cluster_role_arn

  node_group_role_arn =
    module.iam.eks_node_group_role_arn
}
```

---

# Terraform Flow

Infrastructure dependency chain:

```text
IAM Module
    ↓
Creates IAM Roles
    ↓
Outputs Role ARNs
    ↓
EKS Module consumes ARNs
    ↓
EKS Cluster Created
    ↓
Node Group Created
    ↓
Applications Deployed
```

---

# Future Integrations

This IAM module will later be extended for:

## AWS Load Balancer Controller (Ingress)

Required for:

```text
Ingress
     ↓
Automatic ALB Creation
```

Using:

```text
IAM Roles for Service Accounts (IRSA)
```

---

## EBS CSI Driver

Required for:

```text
Persistent Volumes
```

Used for:

- Stateful applications
- Databases inside Kubernetes

---

## ExternalDNS

Used for:

```text
Route53 DNS automation
```

Example:

```text
api.company.com
```

---

# Security Best Practices Implemented

✅ Least privilege approach

✅ Separate IAM roles

✅ AWS managed policies

✅ Modular Terraform design

✅ Reusable architecture

✅ Production naming convention

✅ Future-ready for IRSA

---

# Conclusion

This module provides the foundational IAM layer for Amazon EKS.

It creates secure IAM roles for:

- EKS Control Plane
- Worker Nodes

and prepares the infrastructure for:

- Kubernetes workloads
- Ingress Controller
- Auto Scaling
- Future production-grade AWS integrations
