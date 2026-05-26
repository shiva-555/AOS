# VPC Module

## Overview

This Terraform module provisions a production-style Virtual Private Cloud (VPC) architecture in AWS.

The VPC is designed to support a secure, scalable, and highly available infrastructure for:

- Frontend applications
- Backend applications
- Databases (RDS)
- Kubernetes (EKS)
- Load Balancers (ALB)

The architecture follows a multi-tier network design with subnet isolation and high availability across multiple Availability Zones.

---

# Architecture Overview

The VPC is divided into three logical layers:

```text
Internet
    ↓
Internet Gateway
    ↓
Public Subnets
    ↓
Application Load Balancer (ALB)
    ↓
Private App Subnets
    ├── Frontend EC2
    ├── Backend EC2
    └── EKS Worker Nodes
    ↓
Private Data Subnets
    └── RDS Database
```

---

# Network Architecture

```text
                    INTERNET
                        │
                        ▼
              Internet Gateway (IGW)
                        │
         ┌──────────────┴──────────────┐
         ▼                             ▼
 Public Subnet AZ1              Public Subnet AZ2
   (ALB / NAT)                    (ALB / NAT)
         │                             │
         ▼                             ▼
   NAT Gateway AZ1              NAT Gateway AZ2
         │                             │
         ▼                             ▼
Private App Subnet AZ1      Private App Subnet AZ2
 (Frontend/Backend)          (Frontend/Backend)
         │                             │
         └───────────┬─────────────────┘
                     ▼
           Private Data Subnets
                 (RDS/MySQL)
```

---

# Resources Created

This module provisions the following resources.

---

## 1. VPC

Terraform Resource:

```hcl
resource "aws_vpc" "vpc"
```

### Purpose

The VPC acts as the isolated private network for all infrastructure resources.

All AWS services inside this project are deployed into this VPC.

Example:

```text
Frontend EC2
Backend EC2
RDS
EKS Cluster
ALB
```

All communicate privately inside the VPC.

---

### CIDR Block

The VPC uses a CIDR block provided through variables.

Example:

```hcl
vpc_cidr = "10.0.0.0/16"
```

This provides:

```text
65,536 private IP addresses
```

Enough for future scaling.

---

### Why VPC is Required

Without a VPC:

- Resources cannot communicate privately
- No subnet segregation
- No network isolation
- No routing control

---

## 2. Availability Zones Data Source

Terraform Resource:

```hcl
data "aws_availability_zones" "available_zones"
```

### Purpose

Fetches available Availability Zones dynamically.

Example:

```text
eu-north-1a
eu-north-1b
```

Why used?

To distribute infrastructure across multiple AZs for High Availability.

---

## 3. Public Subnets

Terraform Resources:

```hcl
aws_subnet.public_subnet_az1
aws_subnet.public_subnet_az2
```

### Purpose

Public subnets host internet-facing resources.

Used for:

- Application Load Balancer (ALB)
- NAT Gateway

These subnets have direct internet access.

---

### Why Public?

Because ALB must accept requests from users on the internet.

Traffic Flow:

```text
User Browser
      ↓
Internet
      ↓
ALB (Public Subnet)
```

---

### High Availability

Two public subnets are created:

```text
AZ1
AZ2
```

Why?

If one Availability Zone fails:

```text
Traffic shifts to healthy AZ
```

---

## 4. Private Application Subnets

Terraform Resources:

```hcl
aws_subnet.private_app_subnet_az1
aws_subnet.private_app_subnet_az2
```

### Purpose

Used for application workloads.

Resources deployed here:

```text
Frontend EC2
Backend EC2
EKS Worker Nodes
Containers
```

---

### Why Private?

Applications should not be directly exposed to the internet.

Instead:

```text
Internet
    ↓
ALB
    ↓
Private EC2 / EKS
```

This improves security.

---

### Internet Access?

Private subnets cannot directly access the internet.

Instead they use:

```text
NAT Gateway
```

For:

- Package installation
- Docker image pulling
- Software updates

Flow:

```text
Private EC2
      ↓
Private Route Table
      ↓
NAT Gateway
      ↓
Internet Gateway
      ↓
Internet
```

---

## 5. Private Data Subnets

Terraform Resources:

```hcl
aws_subnet.private_data_subnet_az1
aws_subnet.private_data_subnet_az2
```

### Purpose

Dedicated subnet layer for databases.

Used for:

```text
RDS MySQL
```

---

### Why Separate Data Layer?

Database isolation.

Benefits:

- Better security
- Reduced attack surface
- Compliance readiness
- Controlled access

Only backend services should access database.

Flow:

```text
Frontend
    ✖ No access

Backend
    ✔ Access allowed

RDS
    Private only
```

---

## 6. Internet Gateway

Terraform Resource:

```hcl
resource "aws_internet_gateway" "internet_gateway"
```

### Purpose

Allows internet connectivity to public subnets.

Without IGW:

```text
ALB not reachable
NAT not functional
```

Flow:

```text
Internet
    ↓
Internet Gateway
    ↓
Public Subnet
```

---

## 7. Public Route Table

Terraform Resource:

```hcl
resource "aws_route_table" "public_route_table"
```

### Purpose

Defines routing rules for public subnets.

Contains route:

```text
0.0.0.0/0 → Internet Gateway
```

Meaning:

All outbound traffic goes to internet.

Used by:

```text
Public Subnet AZ1
Public Subnet AZ2
```

---

## 8. Route Table Associations

Terraform Resources:

```hcl
aws_route_table_association.public_subnet_az1_route_table_association
aws_route_table_association.public_subnet_az2_route_table_association
```

### Purpose

Associates public route table with public subnets.

Without association:

Subnets would not know how to route traffic.

---

# How This Module Is Used

This VPC module acts as the foundation of the infrastructure.

Other modules consume outputs from this module.

Dependency Flow:

```text
VPC Module
    ↓
Subnets + VPC ID
    ↓
Used by:

Security Groups
EC2
RDS
ALB
NAT Gateway
EKS
```

Example:

### Security Group Module

Uses:

```hcl
module.vpc.vpc_id
```

---

### Frontend EC2

Uses:

```hcl
module.vpc.private_app_subnet_az1_id
```

---

### Backend EC2

Uses:

```hcl
module.vpc.private_app_subnet_az2_id
```

---

### RDS Module

Uses:

```hcl
module.vpc.private_data_subnet_az1_id
module.vpc.private_data_subnet_az2_id
```

---

### ALB Module

Uses:

```hcl
module.vpc.public_subnet_az1_id
module.vpc.public_subnet_az2_id
```

---

### EKS Module

Worker Nodes:

```text
Private App Subnets
```

Load Balancer:

```text
Public Subnets
```

---

# Terraform Flow

Infrastructure dependency chain:

```text
VPC
   ↓
Subnets
   ↓
Internet Gateway
   ↓
Route Tables
   ↓
NAT Gateway
   ↓
Security Groups
   ↓
EC2 / RDS / ALB / EKS
```

---

# High Availability Design

This module follows Multi-AZ architecture.

Resources are distributed across:

```text
AZ1
AZ2
```

Benefits:

- Fault tolerance
- Better uptime
- Disaster resilience

If one AZ fails:

```text
Traffic continues
```

---

# Security Best Practices Implemented

✅ Public and private subnet segregation

✅ Database isolation

✅ Multi-AZ architecture

✅ No direct internet access to backend

✅ Internet-facing ALB only

✅ Private application layer

✅ Dedicated data layer

✅ NAT Gateway for secure outbound access

---

# Future Enhancements

This VPC architecture is ready for:

- Amazon EKS
- Auto Scaling Groups
- Bastion Host
- VPN
- Transit Gateway
- VPC Peering
- WAF
- Service Mesh

---

# Conclusion

This module provides the networking foundation for a production-grade AWS infrastructure.

It establishes:

- Secure networking
- High availability
- Scalability
- Private application hosting
- Database isolation
- Kubernetes readiness

The VPC module serves as the base dependency for all other infrastructure components.