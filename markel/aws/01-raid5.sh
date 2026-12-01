#!/bin/bash
# Tarea 1 - RAID-5 con 3 volumenes EBS montado en /srv (instancia Ubuntu 24.04)
set -e
sudo apt-get update -y && sudo apt-get install -y mdadm
sudo mdadm --create /dev/md0 --level=5 --raid-devices=3 --run /dev/nvme1n1 /dev/nvme2n1 /dev/nvme3n1
sudo mkfs.ext4 -q /dev/md0
sudo mkdir -p /srv && sudo mount /dev/md0 /srv
# Esperar a que termine la sincronizacion antes de guardar la config (evita spares=1)
sudo mdadm --wait /dev/md0 || true
sudo mdadm --detail --scan | sudo tee -a /etc/mdadm/mdadm.conf
sudo update-initramfs -u
UUID=$(sudo blkid -s UUID -o value /dev/md0)
echo "UUID=$UUID /srv ext4 defaults,nofail 0 2" | sudo tee -a /etc/fstab
cat /proc/mdstat; df -h /srv
