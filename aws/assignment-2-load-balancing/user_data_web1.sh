#!/bin/bash

# Install Apache
dnf install httpd -y

# Start Apache and enable it on boot
systemctl enable --now httpd

# Create the homepage
echo "<h1>Hello from Web Server 1</h1>" > /var/www/html/index.html