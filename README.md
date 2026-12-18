# ansible-ssm-fetch-poc

Generate a compliance checklist on Windows EC2 instances and copy it back over `aws_ssm`,
through a central S3 bucket. The checklist step is a stub that writes a random string.

All environment values live in two files: `.env` (gitignored, from `env.example`) and
`inventory/hosts.yml` (stub values to replace). Nothing else needs editing.

## Steps
1. On a machine with the AWS CLI and admin profiles for the hub and each spoke account,
   deploy the hub stack and one spoke role per account:
   ```
   git clone https://github.com/RyanMillerC/ansible-ssm-fetch-poc.git && cd ansible-ssm-fetch-poc
   cp env.example .env   # fill it in
   ./deploy.sh up
   ```
2. Launch the controller in the hub account with the `SsmHubController` instance profile.
3. Copy `bootstrap-controller.sh` to the controller and run it as root. It installs git,
   ansible-core, boto3, the Session Manager plugin and the collections, and creates the
   `ansible` user (no sudo). As that user (`sudo -iu ansible`), clone the
   repo, copy `.env` over and replace the stub values in `inventory/hosts.yml`: one group per spoke, with its
   profile and instance IDs.
4. As `ansible`, add a profile per spoke to `~/.aws/config`:
   ```
   [profile spoke_account_a]
   role_arn = arn:aws:iam::<account-id>:role/SsmSpokeAccess
   credential_source = Ec2InstanceMetadata
   ```
5. Run it as `ansible`. It writes `fetched/<instance-id>-checklist.txt`:
   ```
   set -a; . ./.env; set +a
   ansible-playbook playbooks/fetch.yml
   ```
6. Tear down from the step 1 machine with `./deploy.sh down`. Run it after a failed `up` too.
