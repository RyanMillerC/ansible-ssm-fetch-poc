#!/usr/bin/env bash
# Prepare a RHEL 9 controller: ansible-core from dnf, boto3 from pip, the Session Manager
# plugin and the collections in requirements.yml. Run as root.
set -euo pipefail
cd "$(dirname "$0")"

# --- Ansible ---
dnf install -y git ansible-core
# RHEL 9 ships no python3-boto3 (EPEL only). ansible-core may not run on python3,
# so install boto3 with pip into that interpreter, read from ansible's shebang.
ansible_python="$(head -1 /usr/bin/ansible | cut -c3- | cut -d' ' -f1)"
dnf install -y "$(basename "$ansible_python")-pip"
"$ansible_python" -m pip install boto3
ansible-galaxy collection install -r requirements.yml

# --- Session Manager plugin ---
# The RPM has no embedded signature, only a detached .sig, so hardened hosts
# (localpkg_gpgcheck=1) reject it. Verify the .sig with gpg, then skip dnf's check.
plugin_url="https://s3.amazonaws.com/session-manager-downloads/plugin/latest/linux_64bit/session-manager-plugin.rpm"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT
export GNUPGHOME="$work_dir/gnupg"
mkdir -m 700 "$GNUPGHOME"

# https://docs.aws.amazon.com/systems-manager/latest/userguide/install-plugin-linux-verify-signature.html
# Fingerprint: 7959 6371 24CE 093A D501 D47A 2C4D 4AFF 6F67 57EE
gpg --batch --quiet --import <<'EOF'
-----BEGIN PGP PUBLIC KEY BLOCK-----

mFIEZ5ERQxMIKoZIzj0DAQcCAwQjuZy+IjFoYg57sLTGhF3aZLBaGpzB+gY6j7Ix
P7NqbpXyjVj8a+dy79gSd64OEaMxUb7vw/jug+CfRXwVGRMNtIBBV1MgU1NNIFNl
c3Npb24gTWFuYWdlciA8c2Vzc2lvbi1tYW5hZ2VyLXBsdWdpbi1zaWduZXJAYW1h
em9uLmNvbT4gKEFXUyBTeXN0ZW1zIE1hbmFnZXIgU2Vzc2lvbiBNYW5hZ2VyIFBs
dWdpbiBMaW51eCBTaWduZXIgS2V5KYkBAAQQEwgAqAUCZ5ERQ4EcQVdTIFNTTSBT
ZXNzaW9uIE1hbmFnZXIgPHNlc3Npb24tbWFuYWdlci1wbHVnaW4tc2lnbmVyQGFt
YXpvbi5jb20+IChBV1MgU3lzdGVtcyBNYW5hZ2VyIFNlc3Npb24gTWFuYWdlciBQ
bHVnaW4gTGludXggU2lnbmVyIEtleSkWIQR5WWNxJM4JOtUB1HosTUr/b2dX7gIe
AwIbAwIVCAAKCRAsTUr/b2dX7rO1AQCa1kig3lQ78W/QHGU76uHx3XAyv0tfpE9U
oQBCIwFLSgEA3PDHt3lZ+s6m9JLGJsy+Cp5ZFzpiF6RgluR/2gA861M=
=2DQm
-----END PGP PUBLIC KEY BLOCK-----
EOF

curl -fsSL -o "$work_dir/plugin.rpm" "$plugin_url"
curl -fsSL -o "$work_dir/plugin.rpm.sig" "$plugin_url.sig"
gpg --batch --verify "$work_dir/plugin.rpm.sig" "$work_dir/plugin.rpm"
dnf install -y --nogpgcheck "$work_dir/plugin.rpm"

# --- Check ---
ansible --version | head -1
session-manager-plugin --version
