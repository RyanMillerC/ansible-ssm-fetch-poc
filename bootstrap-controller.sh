#!/usr/bin/env bash
# Prepare a RHEL 9 controller: ansible-core and boto3 from dnf, the Session Manager
# plugin and the collections in requirements.yml. Run as root.
set -euo pipefail
cd "$(dirname "$0")"

dnf install -y git ansible-core python3-boto3
ansible-galaxy collection install -r requirements.yml

dnf install -y "https://s3.amazonaws.com/session-manager-downloads/plugin/latest/linux_64bit/session-manager-plugin.rpm"

ansible --version | head -1
session-manager-plugin --version
