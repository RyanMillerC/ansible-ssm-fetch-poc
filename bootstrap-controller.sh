#!/usr/bin/env bash
# Prepare a RHEL 9 controller: git, vim and Python from dnf, ansible-core and boto3 in a
# venv, the Session Manager plugin, the Ansible collections and an unprivileged
# ansible user to run them. Run as root, before the repo is cloned.
set -euo pipefail
# STIG gives root umask 0077, which hides the venv and collections from the ansible user.
umask 022

# --- fapolicyd (STIG) ---
# Its trust filter excludes /usr/share, so git's Perl sample hooks are untrusted and
# git clone fails copying them. Let only git read its own templates.
# pip-installed Python and collections are not RPM-trusted either, so allow those two
# trees; numbered below 41-shared-obj so their compiled libraries load too.
# Before the venv: pip itself runs from it.
if [[ -d /etc/fapolicyd/rules.d ]]; then
  cat > /etc/fapolicyd/rules.d/65-git-templates.rules <<'RULES'
allow perm=open exe=/usr/bin/git : dir=/usr/share/git-core/templates/
RULES
  cat > /etc/fapolicyd/rules.d/35-ansible.rules <<'RULES'
allow perm=any all : dir=/opt/ansible/
allow perm=any all : dir=/usr/share/ansible/collections/
RULES
  systemctl restart fapolicyd
fi

# --- Ansible ---
# RHEL 9's ansible-core (2.14) is too old for amazon.aws 12 and ships no boto3,
# so run current ansible-core from a venv instead.
dnf install -y git python3.12 vim
python3.12 -m venv /opt/ansible
/opt/ansible/bin/pip install ansible-core boto3
# Not /usr/local/bin: sudo's secure_path leaves it off PATH for `sudo -iu ansible`.
echo 'PATH=/opt/ansible/bin:$PATH' > /etc/profile.d/ansible.sh
# amazon.aws: the Windows transfer path (presigned URLs, no S3 rights on instances)
# was checked on 12.2.0. ansible.windows: fetch uses its win_stat and slurp.
# System path (on Ansible's default search path), so every user sees them. Search
# only it: galaxy skips collections found anywhere, such as root's ~/.ansible.
ANSIBLE_COLLECTIONS_PATH=/usr/share/ansible/collections \
  /opt/ansible/bin/ansible-galaxy collection install -p /usr/share/ansible/collections \
  'amazon.aws:>=12.2.0' \
  ansible.windows

# --- Ansible user (no sudo) ---
id ansible &>/dev/null || useradd --create-home ansible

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
/opt/ansible/bin/ansible --version | head -1
/usr/local/bin/session-manager-plugin --version
