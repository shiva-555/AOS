# Navyojana EKS Infrastructure Documentation

# Table of Contents

1. Project Overview
2. Architecture Overview
3. EKS Cluster Type
4. Infrastructure Components
5. Network Architecture
6. Request Flow (End-to-End)
7. IAM Roles and Policies
8. Security Groups
9. EKS Worker Nodes (Self Managed)
10. Node Registration Flow
11. Kubernetes Components
12. Terraform Module Flow
13. Troubleshooting Performed
14. Debugging Commands
15. SSM Access Commands
16. Important kubectl Commands
17. Common Issues and Fixes
18. Production Recommendations

---

# 1. Project Overview

This project deploys a production-style Kubernetes platform on AWS using Amazon EKS with Terraform.

The architecture includes:

* Amazon EKS Control Plane
* Self-managed worker nodes (EC2 instances)
* Private networking
* Security groups
* IAM roles and policies
* Kubernetes system components
* AWS Systems Manager (SSM) access
* Container runtime using containerd

Cluster Details:

* **Cluster Name:** navyojana-eks-cluster
* **Region:** eu-north-1
* **Platform:** AWS EKS
* **Node Type:** Self-managed worker nodes
* **Operating System:** Amazon Linux 2023
* **Container Runtime:** containerd
* **Kubernetes Version:** v1.33

---

# 2. Architecture Overview

Current Architecture:

Internet User
↓
Application Load Balancer (ALB)
↓
Kubernetes Service
↓
Pods Running Inside EKS Worker Nodes
↓
Backend Services / Database

AWS Infrastructure:

VPC
├── Public Subnets
│ └── ALB
│
├── Private App Subnet AZ1
│ └── Worker Node 1
│
├── Private App Subnet AZ2
│ └── Worker Node 2
│
└── Private DB Subnets
└── RDS Database

---

# 3. EKS Cluster Type

## Important Clarification

This is **NOT an AWS Managed Node Group cluster**.

This setup uses:

## Self-Managed EKS Worker Nodes

Meaning:

* EKS control plane is managed by AWS
* Worker nodes are manually managed EC2 instances
* Worker nodes are created using Terraform
* Node bootstrap is handled manually
* IAM roles are attached manually
* aws-auth ConfigMap is configured manually

### Why this is called Self Managed?

Because EC2 worker nodes are not created by:

aws_eks_node_group

Instead, worker nodes are manually provisioned.

### Managed vs Self Managed

### Managed Node Group

AWS manages:

* EC2 lifecycle
* upgrades
* scaling
* registration
* patching

Terraform resource:

aws_eks_node_group

### Self Managed Node

User manages:

* EC2 instances
* launch template
* IAM
* bootstrap
* scaling
* upgrades
* node joining

Terraform resources:

* aws_instance
* launch template
* autoscaling group

Your setup:

**Self Managed EKS Cluster**

---

# 4. Infrastructure Components

Current Components:

## Networking

* VPC
* Public Subnets
* Private App Subnets
* Route Tables
* NAT Gateway
* Internet Gateway

## EKS

* EKS Control Plane
* Worker Nodes
* kube-proxy
* CoreDNS
* AWS VPC CNI

## IAM

* EKS Cluster Role
* EKS Node Role
* Instance Profile

## Security

* Cluster Security Group
* Worker Node Security Group
* ALB Security Group

## Access

* AWS Systems Manager (SSM)

---

# 5. Network Architecture

## Public Subnets

Purpose:

* ALB Deployment

Traffic:

Internet → ALB

No worker nodes are deployed here.

---

## Private App Subnet AZ1

Purpose:

* EKS Worker Node

Contains:

* Worker Node EC2

Subnet:

private_app_subnet_az1

---

## Private App Subnet AZ2

Purpose:

* EKS Worker Node

Contains:

* Worker Node EC2

Subnet:

private_app_subnet_az2

---

## Why Worker Nodes Have No Public IP?

Security Best Practice.

Advantages:

* More secure
* Not internet exposed
* Accessible only internally
* Access via SSM

Internet access works through:

NAT Gateway

---

# 6. Request Flow (End-to-End)

## User Access Flow

Step 1:

User accesses application:

http://application-domain.com

↓

Step 2:

Request reaches:

Application Load Balancer

(ALB is deployed in Public Subnet)

↓

Step 3:

ALB forwards request to:

Kubernetes Service

↓

Step 4:

Kubernetes Service forwards traffic to:

Pods

↓

Step 5:

Pod processes request

↓

Step 6:

Backend service communicates with:

Database / APIs

↓

Step 7:

Response returned to user

---

## Internal Kubernetes Flow

User Request

↓

ALB

↓

Target Group

↓

NodePort / Service

↓

kube-proxy

↓

Pod IP

↓

Application Container

---

# 7. IAM Roles and Policies

## EKS Cluster Role

Role Name:

navyojana-eks-cluster-role

Purpose:

Allows EKS control plane to manage AWS resources.

Attached Policies:

### AmazonEKSClusterPolicy

Purpose:

Allows:

* Cluster creation
* Security group management
* API communication

---

## EKS Worker Node Role

Role Name:

navyojana-eks-node-group-role

Purpose:

Allows worker nodes to:

* Join cluster
* Pull images
* communicate with EKS

Attached Policies:

### AmazonEKSWorkerNodePolicy

Purpose:

Allows worker node communication with EKS API server.

Required for:

Node registration.

---

### AmazonEC2ContainerRegistryReadOnly

Purpose:

Allows pulling images from ECR.

Without this:

Pods fail to pull image.

---

### AmazonEKS_CNI_Policy

Purpose:

Required by:

AWS VPC CNI plugin.

Handles:

* Pod networking
* ENI attachment
* IP allocation

---

### AmazonSSMManagedInstanceCore

Purpose:

Allows SSM access.

Without this:

You cannot access private worker nodes.

---

## Instance Profile

Attached to EC2 Worker Nodes.

Purpose:

EC2 assumes node IAM role.

---

# 8. Security Groups

## ALB Security Group

Allowed:

* HTTP 80
* HTTPS 443

Source:

0.0.0.0/0

Purpose:

Public internet access.

---

## Worker Node Security Group

### Node-to-node communication

Rule:

All traffic

Why:

Nodes communicate internally.

---

### Port 443

Purpose:

Worker node → EKS control plane

Why important?

Worker nodes contact API server.

Without this:

Nodes cannot join cluster.

Error observed:

dial tcp x.x.x.x:443: i/o timeout

---

### Port 10250

Purpose:

Control Plane → kubelet

Why important?

API server communicates with kubelet.

Without this:

kubectl logs
kubectl exec
health checks fail.

---

### DNS Ports

53 TCP
53 UDP

Purpose:

Pod DNS resolution.

---

# 9. EKS Worker Nodes

Current Worker Nodes:

* Node 1 → private_app_subnet_az1
* Node 2 → private_app_subnet_az2

Characteristics:

* Private IP only
* No Public IP
* Amazon Linux 2023
* containerd runtime
* registered via kubelet

---

# 10. Node Registration Flow

Worker node startup process:

EC2 Boot

↓

User Data Script

↓

Bootstrap Script

↓

kubelet Starts

↓

IAM Authentication

↓

aws-auth ConfigMap validation

↓

API Server Communication

↓

Node Registration

↓

kubectl get nodes

↓

Ready State

---

## aws-auth ConfigMap

Purpose:

Maps IAM role to Kubernetes RBAC.

Example:

Role:

arn:aws:iam::<account-id>:role/navyojana-eks-node-group-role

Groups:

* system:bootstrappers
* system:nodes

Without this:

Nodes never join cluster.

---

# 11. Kubernetes Components

## kube-proxy

Purpose:

Handles service networking.

---

## CoreDNS

Purpose:

DNS resolution.

Example:

backend-service.default.svc.cluster.local

---

## AWS VPC CNI (aws-node)

Purpose:

Assigns Pod IP addresses.

Required for:

Pod networking.

---

# 12. Terraform Module Flow

Terraform Dependency Flow:

VPC

↓

IAM

↓

EKS Cluster

↓

Security Groups

↓

Worker Nodes

↓

aws-auth ConfigMap

↓

Pods

---

Modules:

* vpc
* iam
* eks
* security-groups

---

# 13. Troubleshooting Performed

## Issue

Nodes were not joining cluster.

kubectl get nodes

Output:

No resources found

---

## Logs Observed

kubelet logs showed:

dial tcp 10.x.x.x:443: i/o timeout

Meaning:

Worker nodes unable to communicate with EKS API Server.

---

## Root Cause

Missing security group communication between:

Worker Node SG ↔ EKS Cluster SG

---

## Fix Performed

Added:

### Worker → Control Plane

TCP 443

Why?

Required for node registration.

---

### Control Plane → Worker

TCP 10250

Why?

Required for kubelet communication.

---

## Result

Nodes joined successfully.

Command:

kubectl get nodes

Status:

Ready

---

# 14. Debugging Commands

## Check Nodes

```bash
kubectl get nodes -o wide
```

---

## Check Pods

```bash
kubectl get pods -A
```

---

## Describe Node

```bash
kubectl describe node <node-name>
```

---

## Check Events

```bash
kubectl get events -A
```

---

## Check CoreDNS

```bash
kubectl get pods -n kube-system
```

---

## View Logs

```bash
kubectl logs <pod-name>
```

---

## Exec Into Pod

```bash
kubectl exec -it <pod-name> -- sh
```

---

# 15. SSM Access Commands

Get instances:

```bash
aws ec2 describe-instances
```

Connect to worker node:

```bash
aws ssm start-session --target <instance-id>
```

---

Restart kubelet:

```bash
sudo systemctl restart kubelet
```

---

Check kubelet:

```bash
sudo systemctl status kubelet
```

---

Live logs:

```bash
sudo journalctl -u kubelet -f
```

---

# 16. Important kubectl Commands

Cluster Info:

```bash
kubectl cluster-info
```

Get namespaces:

```bash
kubectl get ns
```

Check services:

```bash
kubectl get svc -A
```

Describe pod:

```bash
kubectl describe pod <pod-name>
```

---

# 17. Common Issues and Fixes

## Nodes Not Joining

Cause:

443 blocked.

Fix:

Allow Worker → Cluster SG.

---

## kubectl logs not working

Cause:

10250 blocked.

Fix:

Allow Control Plane → Worker.

---

## Pods not pulling image

Cause:

Missing ECR permissions.

Fix:

Attach:

AmazonEC2ContainerRegistryReadOnly

---

## Unable to access private worker node

Cause:

Missing SSM Policy.

Fix:

Attach:

AmazonSSMManagedInstanceCore

---

# 18. Production Recommendations

1. Use HTTPS with ACM
2. Add Cluster Autoscaler
3. Add External DNS
4. Add Metrics Server
5. Add Prometheus + Grafana
6. Use IRSA
7. Enable CloudWatch Logs
8. Enable AWS Load Balancer Controller
9. Add Horizontal Pod Autoscaler
10. Enable Backup Strategy
