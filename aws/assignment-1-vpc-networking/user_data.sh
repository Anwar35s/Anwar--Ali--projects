#!/bin/bash


dnf update -y


dnf install httpd -y


systemctl enable --now httpd


echo "<h1>My Custom VPC Public Web Server</h1>" > /var/www/html/index.html