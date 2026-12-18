# ansible-ssm-fetch-poc

Generate a compliance checklist on Windows EC2 instances and copy it back over `aws_ssm`,
through a central S3 bucket. The checklist step is a stub that writes a random string.

All environment values live in two gitignored files: `.env` (from `env.example`) and
`inventory.yml` (from `inventory.example.yml`). Nothing else needs editing.

## Deploy the IAM
Needs the AWS CLI. Fill in `.env`, then `./deploy.sh up` (or `down` to remove everything,
also after a failed `up`). It deploys `cloudformation/hub.yml` in the hub account, then
`cloudformation/spoke-role.yml` into each account in `SPOKE_PROFILES`. The EC2 controller
itself is not created.

## Set up the controller
1. Launch an EC2 instance with the hub stack's `ControllerInstanceProfile`. Install Ansible,
   `boto3` and the Session Manager plugin.
2. For each spoke, add a profile to `~/.aws/config`:
   ```
   [profile spoke-a]
   role_arn = arn:aws:iam::<account-id>:role/AnsibleSsmAccess
   credential_source = Ec2InstanceMetadata
   ```
3. `ansible-galaxy collection install -r requirements.yml`
4. Copy `.env` over, and fill in `inventory.yml`: one group per spoke account, with its
   profile and instance IDs.

## Run
```
set -a; . ./.env; set +a
ansible-playbook fetch.yml
```
Writes `fetched/<instance-id>-checklist.txt`.
