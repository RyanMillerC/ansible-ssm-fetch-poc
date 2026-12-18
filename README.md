# ansible-ssm-fetch-poc

Fetch one file from Windows EC2 instances over `aws_ssm`, through a central S3 bucket.

## Deploy the IAM
`cp env.example .env`, fill it in, then `./deploy.sh up` (or `down` to remove everything,
also after a failed `up`). It deploys `cloudformation/hub.yml` in the hub account, then
`cloudformation/spoke-role.yml` into each account in `SPOKE_PROFILES`. These profiles need
rights to create IAM roles and stacks. The EC2 controller itself is not created.

## Set up the controller
1. Launch an EC2 instance with the hub stack's `ControllerInstanceProfile`.
   Install Ansible, the AWS CLI and the Session Manager plugin.
2. For each spoke, add a profile to `~/.aws/config`:
   ```
   [profile spoke-a]
   role_arn = arn:aws:iam::<account-id>:role/AnsibleSsmAccess
   credential_source = Ec2InstanceMetadata
   ```
3. `ansible-galaxy collection install -r requirements.yml`
4. `cp inventory.example.yml inventory.yml` and replace the `CHANGE-ME` values.
   Both `.env` and `inventory.yml` are gitignored.

## Run
`ansible-playbook fetch.yml` writes `fetched/<instance-id>-hosts`.
