# AWS Assignment 2 — Application Load Balancing & High Availability

## Project Overview

As part of my DevOps training with CoderCo, I designed, deployed and tested a highly available web application using an AWS Application Load Balancer and two EC2 instances across separate Availability Zones.

This project builds upon the custom VPC infrastructure implemented in Assignment 1.

The objective was to gain practical experience in load balancing, application health checks, network security, fault tolerance and server recovery.

## Technologies Used

- Amazon VPC
- Amazon EC2
- Application Load Balancer (ALB)
- Target Groups
- Availability Zones
- Security Groups
- Amazon Linux 2023
- Apache HTTP Server
- Bash and EC2 User Data
- Linux and curl
- Git and GitHub

## Architecture Diagram

```mermaid
flowchart TD
    U[Internet Users] -->|HTTP Port 80| IGW[Internet Gateway]

    subgraph VPC[Custom VPC - 10.0.0.0/16]
        IGW --> ALB[Application Load Balancer]
        ALB --> TG[Target Group]

        subgraph AZ1[eu-west-2a]
            S1[Public Subnet - 10.0.1.0/24]
            EC1[EC2 Web Server 1]
            S1 --- EC1
        end

        subgraph AZ2[eu-west-2b]
            S2[Public Subnet - 10.0.3.0/24]
            EC2[EC2 Web Server 2]
            S2 --- EC2
        end

        TG -->|HTTP Port 80| EC1
        TG -->|HTTP Port 80| EC2
    end
```

## Infrastructure Configuration

| Resource | Configuration |
|---|---|
| Region | eu-west-2 (London) |
| VPC | devops-custom-vpc |
| VPC CIDR | 10.0.0.0/16 |
| Public Subnet 1 | 10.0.1.0/24 |
| Public Subnet 2 | 10.0.3.0/24 |
| Availability Zone 1 | eu-west-2a |
| Availability Zone 2 | eu-west-2b |
| Instance Type | t3.micro |
| Operating System | Amazon Linux 2023 |
| Load Balancer | devops-alb1 |
| Target Group | devops-web-tg |
| Listener | HTTP Port 80 |
| Health Check Path | / |

## Implementation

### 1. Network Preparation

Reused the custom VPC, Internet Gateway and public route table created during Assignment 1.

Created a second public subnet in a different Availability Zone to support high availability.

Both public subnets were associated with the existing public route table.

| Destination | Target |
|---|---|
| 10.0.0.0/16 | Local |
| 0.0.0.0/0 | Internet Gateway |

Deploying resources across multiple Availability Zones reduces dependency on a single Availability Zone.

### 2. Security Group Configuration

Created two dedicated security groups to separate public access from backend server access.

#### ALB Security Group

Name: `devops-alb-sg`

| Protocol | Port | Source |
|---|---|---|
| HTTP | 80 | 0.0.0.0/0 |

This allows public users to access the website through the Application Load Balancer.

#### EC2 Security Group

Name: `devops-alb-ec2-sg`

| Protocol | Port | Source |
|---|---|---|
| HTTP | 80 | devops-alb-sg |

This restricts backend HTTP access to traffic originating from the load balancer's security group.

Direct public access to the EC2 web servers is not permitted.

### 3. EC2 Web Server Deployment

Configured two EC2 web servers across separate Availability Zones.

| Instance | Availability Zone | Website Content |
|---|---|---|
| devops-web-1 | eu-west-2a | Hello from Web Server 1 |
| devops-web-2 | eu-west-2b | Hello from Web Server 2 |

Both servers used Apache to serve different homepage content, allowing me to identify which server handled each request.

Public IPv4 addresses were used to provide outbound internet connectivity for package installation without requiring a NAT Gateway.

Backend HTTP access remained restricted through security groups.

### 4. Infrastructure Automation

Used Bash and EC2 User Data to automate web server configuration.

Example deployment script:

```bash
#!/bin/bash

dnf install httpd -y

systemctl enable --now httpd

echo "<h1>Hello from Web Server 1</h1>" > /var/www/html/index.html
```

The second server uses the same configuration with a different homepage message.

Deployment scripts:

- [Web Server 1](./user_data_web1.sh)
- [Web Server 2](./user_data_web2.sh)

EC2 User Data reduces manual configuration and improves deployment consistency.

### 5. Target Group Configuration

Created a target group named `devops-web-tg` and registered both EC2 instances.

| Setting | Value |
|---|---|
| Target Type | Instances |
| Protocol | HTTP |
| Port | 80 |
| Health Check Path | / |
| Success Code | 200 |
| Health Check Interval | 30 seconds |
| Health Check Timeout | 5 seconds |
| Healthy Threshold | 5 |
| Unhealthy Threshold | 2 |

The target group enables the load balancer to identify backend servers and monitor their application health.

### 6. Application Load Balancer

Created an internet-facing Application Load Balancer named `devops-alb1`.

Configured the ALB with:

- IPv4 addressing.
- Two public subnets across separate Availability Zones.
- Dedicated ALB security group.
- HTTP listener on port 80.
- Default forwarding action to `devops-web-tg`.

The Application Load Balancer operates at Layer 7 of the OSI model and distributes HTTP requests across healthy backend servers.

## Testing and Validation

### Test 1 — Target Health

Verified that both EC2 instances were registered and passed their HTTP health checks.

Result:

- Registered targets: 2
- Healthy targets: 2
- Unhealthy targets: 0

This confirmed successful communication between the load balancer and both backend applications.

### Test 2 — Traffic Distribution

Accessed the application through the ALB DNS address using Google Chrome.

Both web servers returned their respective homepage messages.

Performed an additional test using curl:

```bash
for i in {1..10}; do
  curl -sS --max-time 10 http://ALB_DNS_NAME
  echo
done
```

Results:

| Web Server | Requests Received |
|---|---:|
| Web Server 1 | 5 |
| Web Server 2 | 5 |
| Total | 10 |

This demonstrated successful traffic distribution across both EC2 instances.

### Test 3 — High Availability and Failover

Simulated a server failure by manually stopping Web Server 1.

The target group identified that Web Server 1 was no longer available.

Web Server 2 remained healthy and continued serving requests.

Repeated the curl test through the same ALB DNS address.

| Web Server | Requests Received |
|---|---:|
| Web Server 1 | 0 |
| Web Server 2 | 10 |
| Total | 10 |

The application remained accessible during the test despite one backend server being unavailable.

This demonstrated fault tolerance during a single-server failure.

### Test 4 — Server Recovery

Restarted Web Server 1 and monitored its target health.

After the instance successfully passed its health checks, the load balancer resumed distributing traffic across both servers.

| Web Server | Requests Received |
|---|---:|
| Web Server 1 | 5 |
| Web Server 2 | 5 |
| Total | 10 |

No manual changes to the load balancer were required to restore traffic distribution.

### Test 5 — Security Validation

Tested direct access to the public IPv4 addresses of both EC2 instances using curl.

```bash
curl -v --connect-timeout 10 http://EC2_PUBLIC_IP
```

Expected result:

```text
curl: (28) Connection timed out
```

Both direct-access terminal tests timed out while the website remained accessible through the ALB.

This demonstrated that the backend security group prevented direct HTTP access to the EC2 instances during testing.

## Overall Test Results

| Test | Result |
|---|---|
| Multi-AZ deployment | Passed |
| Target registration | Passed |
| Application health checks | Passed |
| ALB website accessibility | Passed |
| Traffic distribution | Passed |
| Single-server failover | Passed |
| Server recovery | Passed |
| Direct EC2 HTTP access restriction | Passed |

### Traffic Distribution Summary

| Scenario | Server 1 | Server 2 |
|---|---:|---:|
| Normal operation | 5 | 5 |
| Server 1 stopped | 0 | 10 |
| Server 1 recovered | 5 | 5 |

A total of 30 requests were successfully served across the three test scenarios.

## Challenges and Troubleshooting

### Incorrect Subnet Association

Initially, the original public subnet was accidentally removed from the public route table when associating the second subnet.

Resolved the issue by associating both public subnets with the same route table.

### Incorrect Security Group Attachment

An ALB security group was initially attached to an EC2 instance instead of the dedicated backend security group.

Corrected the configuration to restrict backend HTTP access to the ALB security group.

### Missing Target Registration

Initially, the target group review displayed zero registered targets.

Resolved the issue by selecting both EC2 instances and including them as pending targets before creating the target group.

### Target Initialization

Both targets initially displayed an Initial health status.

Waited for the ALB to complete its registration and health checks before testing the application.

### Direct Access Testing

Direct browser access initially produced inconsistent observations.

Repeated the tests using curl to obtain clearer results. Both direct EC2 connections timed out as expected.

The exact cause of the earlier browser behavior was not conclusively identified.

## Screenshots

Supporting screenshots are stored in the [screenshots directory](./screenshots/).

Evidence includes:

- Public subnet and route table configuration.
- ALB and EC2 security groups.
- EC2 instance deployment.
- Target group configuration.
- Application Load Balancer deployment.
- Healthy backend targets.
- Website responses from both servers.
- Traffic distribution testing.
- Server failure and failover.
- Server recovery.
- Direct access security testing.

## Key Concepts Learned

| Concept | Purpose |
|---|---|
| Application Load Balancer | Distributes HTTP and HTTPS traffic |
| Listener | Receives incoming requests on a configured protocol and port |
| Target Group | Defines backend targets and health check settings |
| Health Checks | Determine whether applications can receive traffic |
| High Availability | Reduces service disruption during infrastructure failures |
| Fault Tolerance | Allows remaining healthy resources to continue serving requests |
| Security Groups | Control permitted network traffic |
| Auto Scaling Group | Maintains desired instance capacity and supports demand-based scaling |

## Load Balancing vs Auto Scaling

An Application Load Balancer distributes traffic across healthy registered targets.

An Auto Scaling Group manages EC2 instance capacity and can automatically replace unhealthy instances or adjust capacity according to scaling policies.

This project implemented load balancing but did not deploy an Auto Scaling Group.

The failed instance was manually restarted during recovery testing.

## What I Learned

This assignment strengthened my understanding of:

- Reusing existing AWS infrastructure.
- Deploying applications across multiple Availability Zones.
- Configuring Application Load Balancers.
- Registering and monitoring backend targets.
- Understanding application health versus EC2 instance health.
- Restricting backend access through security group references.
- Testing high availability through simulated server failure.
- Verifying application recovery.
- Using curl to test application connectivity.
- Understanding the difference between load balancing and Auto Scaling.

## Production Considerations

For a production environment, I would consider:

- Deploying backend instances in private subnets.
- Implementing an Auto Scaling Group.
- Configuring HTTPS using AWS Certificate Manager.
- Using Route 53 for DNS management.
- Implementing CloudWatch monitoring and alarms.
- Configuring AWS WAF where appropriate.
- Managing infrastructure using Terraform.
- Automating application deployments through CI/CD.

## Cost Management

Application Load Balancers, EC2 instances, EBS volumes and public IPv4 addresses can incur AWS charges.

Unnecessary resources should be deleted after completing the assignment.

Reusable networking infrastructure can be retained for future projects.

## Project Structure

```text
assignment-2-load-balancing/
├── README.md
├── user_data_web1.sh
├── user_data_web2.sh
└── screenshots/
```

## Conclusion

I successfully implemented and tested an AWS Application Load Balancer with two EC2 web servers across separate Availability Zones.

The project demonstrated traffic distribution, application health monitoring, fault tolerance, server recovery and restricted backend access.

This assignment builds upon my previous AWS VPC and Networking project and provides a foundation for developing scalable, secure and highly available cloud applications.

---

Part of my ongoing DevOps Engineering journey with CoderCo.