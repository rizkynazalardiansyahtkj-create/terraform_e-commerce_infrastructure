#!/bin/bash
set -e

dnf install -y iptables-services

# Activated IP Forwading
echo "net.ipv4.ip_forward = 1" > /etc/sysctl.d/99-nat.conf
sysctl -p /etc/sysctl.d/99-nat.conf

# Deteksi otomatis interface jaringan utama (misal ens5)
PRIMARY_IF=$(ip route show default | awk '/default/ {print $5}')

#Konfigurasi NAT Masquerade dan simpan permanen
iptables -t nat -A POSTROUTING -o "$PRIMARY_IF" -j MASQUERADE
iptables -F FORWARD
iptables-save > /etc/sysconfig/iptables

systemctl enable --now iptables