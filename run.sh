#!/usr/bin/env bash
# Load .env and run the fetch playbook. Extra arguments go to ansible-playbook (e.g. -v, --limit).
set -euo pipefail
cd "$(dirname "$0")"
set -a; . ./.env; set +a
exec ansible-playbook playbooks/fetch.yml "$@"
