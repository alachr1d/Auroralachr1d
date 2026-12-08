#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

### Packages

# Wireshark (Qt) with live capture: dumpcap is limited to the wireshark group.
dnf5 install -y wireshark

# ZeroTier: packaged in RPM Fusion nonfree (not in Fedora repos).
if ! dnf5 repo list --all | grep -q '^rpmfusion-nonfree'; then
  dnf5 install -y "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm"
fi
dnf5 install -y --enablerepo='rpmfusion-nonfree*' zerotier-one

### Services
systemctl enable zerotier-one.service
systemctl enable auroralachr1d-groups.service
systemctl enable podman.socket
