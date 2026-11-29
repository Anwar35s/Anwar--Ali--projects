#!/bin/bash

# Update system packages
dnf update -y

# Install Apache web server
dnf install httpd -y

# Start Apache and enable it on boot
systemctl enable --now httpd

# Create a custom HTML homepage
echo "<h1>Hello from my automated EC2 website</h1>" > /var/www/html/index.html