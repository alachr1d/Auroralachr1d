#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

### Packages

# Wireshark (Qt) with live capture: dumpcap is limited to the wireshark group.
dnf5 install -y wireshark

# ZeroTier: Fedora repos first, COPR fallback.
if ! dnf5 install -y zerotier-one; then
  dnf5 -y copr enable atim/zerotier-one
  dnf5 install -y zerotier-one
  dnf5 -y copr disable atim/zerotier-one
fi

### Services
systemctl enable zerotier-one.service
systemctl enable auroralachr1d-groups.service
systemctl enable podman.socket
