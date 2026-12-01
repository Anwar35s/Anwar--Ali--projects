# AWS Assignment 1 — VPC & Networking

## Project Overview

As part of my DevOps training with CoderCo, I designed, deployed and tested a custom AWS network from scratch.

The objective was to develop practical experience with AWS networking, infrastructure security, automation and troubleshooting by implementing a network with public and private resources.

## Technologies Used

- Amazon VPC
- Amazon EC2
- Amazon Linux 2023
- Internet Gateway
- NAT Gateway
- Elastic IP
- Route Tables
- Security Groups
- Apache HTTP Server
- Bash
- EC2 User Data
- SSH and Bastion Host
- Git and GitHub

## Network Architecture

```mermaid
flowchart TD
    User["MacBook / Administrator"]
    Internet["Internet"]
    IGW["Internet Gateway"]

    subgraph VPC["Custom VPC - 10.0.0.0/16"]
        subgraph Public["Public Subnet - 10.0.1.0/24"]
            PublicEC2["Public EC2 / Bastion Host"]
            NAT["NAT Gateway + Elastic IP"]
        end

        subgraph Private["Private Subnet - 10.0.2.0/24"]
            PrivateEC2["Private EC2 - No Public IP"]
        end
    end

    User -->|SSH / HTTP| Internet
    Internet --> IGW
    IGW --> PublicEC2
    PublicEC2 -->|SSH via Local Route| PrivateEC2
    PrivateEC2 -->|Outbound Internet| NAT
    NAT --> IGW
    IGW --> Internet
```

## Infrastructure Configuration

| Resource | Configuration |
|---|---|
| Region | eu-west-2 (London) |
| Availability Zone | eu-west-2a |
| VPC | 10.0.0.0/16 |
| Public Subnet | 10.0.1.0/24 |
| Private Subnet | 10.0.2.0/24 |
| Public EC2 Private IP | 10.0.1.68 |
| Private EC2 IP | 10.0.2.199 |
| Instance Type | t3.micro |
| Operating System | Amazon Linux 2023 |
| Storage | 8 GiB gp3 per instance |

## Implementation

### 1. Custom VPC

Created a custom Virtual Private Cloud named `devops-custom-vpc` with a CIDR range of `10.0.0.0/16`.

The /16 range provides sufficient address space for multiple smaller subnets and future infrastructure expansion.

![Custom VPC](screenshots/01-custom-vpc.png)

### 2. Public and Private Subnets

Created two separate subnets:

- `devops-public-subnet` — 10.0.1.0/24
- `devops-private-subnet` — 10.0.2.0/24

This separates publicly accessible resources from private infrastructure.

![Public and Private Subnets](screenshots/02-subnets.png)

### 3. Internet Gateway

Created an Internet Gateway named `devops-igw` and attached it to the custom VPC.

The Internet Gateway provides internet connectivity for appropriately configured public resources.

![Internet Gateway](screenshots/03-internet-gateway.png)

### 4. NAT Gateway and Elastic IP

Allocated an Elastic IP and created a public NAT Gateway named `devops-nat-gateway` inside the public subnet.

The NAT Gateway allows the private EC2 instance to initiate outbound internet connections without requiring its own public IPv4 address.

An Elastic IP provides a static public IPv4 address that remains allocated until explicitly released.

![NAT Gateway](screenshots/04-nat-gateway.png)

### 5. Route Tables

Created separate route tables and associated them with their respective subnets.

#### Public Route Table

| Destination | Target |
|---|---|
| 10.0.0.0/16 | Local |
| 0.0.0.0/0 | Internet Gateway |

![Public Route Table](screenshots/05-public-route-table.png)

#### Private Route Table

| Destination |