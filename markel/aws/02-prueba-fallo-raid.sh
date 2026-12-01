#!/bin/bash
# Tarea 2 - Prueba de fallo de un disco del RAID-5
sudo dd if=/dev/urandom of=/srv/test.bin bs=1M count=200 status=none
sha256sum /srv/test.bin | sudo tee /srv/test.sha256
sudo mdadm --manage /dev/md0 --fail /dev/nvme3n1
sed -n 2,3p /proc/mdstat   # esperado [_UU]
sudo mdadm --detail /dev/md0 | grep -E 'State :|Failed|Active Dev'
sha256sum -c /srv/test.sha256   # esperado OK
sudo mdadm --manage /dev/md0 --remove /dev/nvme3n1
sudo mdadm --zero-superblock /dev/nvme3n1
sudo mdadm --manage /dev/md0 --add /dev/nvme3n1
sudo mdadm --wait /dev/md0
sed -n 2,3p /proc/mdstat   # esperado [UUU]
sha256sum -c /srv/test.sha256
