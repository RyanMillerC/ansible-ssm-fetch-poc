# ansible-ssm-fetch-poc

Fetch one file from a Windows EC2 instance over `aws_ssm`, via a central S3 bucket.

## Setup
1. `ansible-galaxy collection install -r requirements.yml`
2. `~/.aws/config` profile `spoke-a` that assumes the spoke's access role
   (needs `ssm:StartSession` and S3 get/put/delete on the bucket).
3. The bucket policy allows the role (see IAM below). The Windows instance only needs SSM and network access to S3.
4. Edit `inventory.yml` (the `CHANGE-ME` values).

## Run
`ansible-playbook fetch.yml` writes `fetched/<instance-id>-hosts`.

## IAM (CloudFormation)
1. Hub: deploy `cloudformation/hub.yml` (`OrgId`, `BucketName`), then attach its
   `AnsibleSsmController` policy to the identity that runs Ansible.
2. Spokes: deploy `cloudformation/spoke-role.yml` as a service-managed StackSet to the
   org or an OU (`HubAccountId`, `ControllerPrincipalArn`, `BucketName`).
3. In `~/.aws/config`, point each `spoke-*` profile at `role/AnsibleSsmAccess` in that account.
