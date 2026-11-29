# AWS Secure Web Server & Persistent Storage

## Project Overview

This hands-on DevOps project demonstrates how to deploy, automate and manage an Apache web server on AWS EC2, configure network access using security groups, and implement persistent storage using Amazon EBS.

The project also focuses on Linux administration, infrastructure automation and practical troubleshooting.

## Technologies Used

- Amazon Web Services (AWS)
- Amazon EC2
- Amazon EBS
- AWS Security Groups
- Amazon Linux 2023
- Apache HTTP Server
- Bash scripting
- SSH
- Git and GitHub

## Project Architecture

```text
Internet
    |
Security Group
    |-- HTTP (Port 80)
    |-- SSH (Port 22 - Restricted IP)
    |
EC2 Instance
    |-- Apache Web Server
    |-- User Data Automation
    |
    |-- 8 GiB Root EBS Volume
    |-- 1 GiB Additional EBS Volume
            |-- ext4 Filesystem
            |-- /data
            |-- test.txt
```

## Manual Web Server Deployment

Initially, I deployed an EC2 instance and manually installed and configured Apache.

```bash
sudo dnf update -y
sudo dnf install httpd -y
sudo systemctl enable --now httpd
```

I verified that the website was accessible through the EC2 public IPv4 address.

## Automated Deployment

I launched another EC2 instance using a Bash User Data script to automate the installation and configuration of Apache.

The automation script is available in `user_data.sh`.

This reduced the need for manual server configuration.

## Security Configuration

- Restricted SSH access to my public IP address.
- Allowed public HTTP traffic on port 80.
- Used SSH key-based authentication.
- Stored private SSH keys outside the GitHub repository.

This is a learning environment. HTTPS and production-level security hardening are outside the current project scope.

## EBS Persistent Storage

I created and attached an additional 1 GiB EBS volume to the EC2 instance.

### Identify and inspect the volume

```bash
lsblk
sudo file -s /dev/nvme1n1
lsblk -f
sudo wipefs -n /dev/nvme1n1
```

### Format and mount the volume

**Warning:** Formatting destroys existing filesystem data. Confirm the device is the intended empty volume before running `mkfs.ext4`. Device names may differ between instances.

```bash
sudo mkfs.ext4 /dev/nvme1n1
sudo mkdir /data
sudo mount /dev/nvme1n1 /data
df -h
```

### Create persistent data

```bash
echo "My AWS persistent storage is working" | sudo tee /data/test.txt
cat /data/test.txt
```

### Configure automatic mounting

I retrieved the filesystem UUID and backed up the existing filesystem configuration.

```bash
sudo blkid /dev/nvme1n1
sudo cp /etc/fstab /etc/fstab.bak
sudo nano /etc/fstab
```

I added the following configuration using the volume's filesystem UUID:

```text
UUID=<filesystem-uuid> /data ext4 defaults,nofail 0 2
```

I then validated the configuration and tested remounting.

```bash
sudo systemctl daemon-reload
sudo findmnt --verify
sudo umount /data
sudo mount -a
```

## Troubleshooting

### 1. SSH Connection Timeout

**Problem:** Unable to connect to the EC2 instance through SSH.

**Investigation:** Checked the public IPv4 address and security group configuration.

**Lesson:** Automatically assigned public IPv4 addresses can change after stopping and starting an EC2 instance.

### 2. Mount Point Does Not Exist

**Problem:**

```text
mount: /data: mount point does not exist.
```

**Solution:** Created the missing mount directory before mounting the volume.

```bash
sudo mkdir /data
```

### 3. Permission Denied

**Problem:** Unable to create a file inside the root-owned mounted filesystem.

**Solution:** Used elevated permissions to create and write to the file.

```bash
sudo touch /data/test.txt
```

### 4. Filesystem Target Is Busy

**Problem:**

```text
umount: /data: target is busy.
```

**Root Cause:** Another SSH session was using `/data` as its current working directory.

**Investigation:**

```bash
sudo fuser -vm /data
ps -fp 29234
sudo readlink /proc/29234/cwd
```

The default termination signal did not close the Bash session. After identifying the process, I resolved the issue using:

```bash
kill -HUP 29234
```

I successfully unmounted and remounted the volume afterwards.

The process ID was specific to this troubleshooting session. Always identify the correct process before sending a signal.

## Results and Lessons Learned

- Deployed a working Apache website on a t3.micro EC2 instance in the London region.
- Automated Apache installation and homepage creation using EC2 User Data.
- Restricted SSH access while allowing public HTTP traffic.
- Configured UUID-based automatic mounting for an additional EBS volume and verified that the test file remained accessible after stopping and starting the instance.
- Learned to investigate connectivity, filesystem permissions and busy mount points using Linux troubleshooting commands.

This project is part of my ongoing AWS learning with CoderCo.

## Project Screenshots

### EC2 Instance
Successfully deployed a t3.micro EC2 instance with all status checks passed.

![EC2 Instance](screenshots/ec2-instance.png)

### Security Group Configuration
Restricted SSH access and allowed public HTTP traffic.

![Security Groups](screenshots/security-groups.png)

### Automated Deployment Script
Bash User Data script used to automate Apache installation and configuration.

![User Data Script](screenshots/user-data-script.png)

### Working Website
Successfully deployed an automated Apache web server.

![Automated Website](screenshots/automated-website.png)

### EBS Persistent Storage
Verified mounted storage, persistent data and active Apache service.

![EBS Storage](screenshots/ebs-persistent-storage.png)
