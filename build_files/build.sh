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

# Extra Plasma widgets (Notes sticky note, Dictionary, Color Picker, etc.); Aurora leaves them out.
dnf5 install -y kdeplasma-addons

### Signature policy: only accept auroralachr1d images signed with our cosign key.
# Start from the base image's policy wherever it lives; write the result to /etc.
POLICY=/etc/containers/policy.json
for src in /etc/containers/policy.json /usr/etc/containers/policy.json /usr/share/containers/policy.json; do
  if [ -f "$src" ]; then BASE_POLICY="$src"; break; fi
done
if [ -z "${BASE_POLICY:-}" ]; then
  echo '{"default":[{"type":"insecureAcceptAnything"}],"transports":{"docker":{}}}' > /tmp/base-policy.json
  BASE_POLICY=/tmp/base-policy.json
fi
echo "Base policy: $BASE_POLICY"
mkdir -p /etc/containers
jq '.transports.docker["ghcr.io/alachr1d/auroralachr1d"] = [{"type":"sigstoreSigned","keyPath":"/etc/pki/containers/auroralachr1d.pub","signedIdentity":{"type":"matchRepository"}}]' "$BASE_POLICY" > /tmp/policy.json
mv /tmp/policy.json "$POLICY"
cat "$POLICY"

### ujust recipes (ujust setup-desktop)
mkdir -p /usr/share/ublue-os/just
echo 'import "/usr/share/auroralachr1d/desktop/desktop.just"' >> /usr/share/ublue-os/just/60-custom.just

### Services
systemctl enable zerotier-one.service
systemctl enable auroralachr1d-groups.service
systemctl enable podman.socket
