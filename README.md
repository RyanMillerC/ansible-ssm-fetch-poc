# ansible-ssm-fetch-poc

Fetch one file from a Windows EC2 instance over `aws_ssm`, via a central S3 bucket.

## Setup
1. `ansible-galaxy collection install -r requirements.yml`
2. `~/.aws/config` profile `spoke-a` that assumes the spoke's access role (see IAM below).
3. The bucket policy allows the role (see IAM below). The Windows instance only needs SSM and network access to S3.
4. Edit `inventory.yml` (the `CHANGE-ME` values).

## Run
`ansible-playbook fetch.yml` writes `fetched/<instance-id>-hosts`.

## IAM (CloudFormation)
1. Hub: deploy `cloudformation/hub.yml` (`OrgId`, `BucketName`), then attach the
   `AnsibleSsmController` instance profile to the EC2 controller. The controller needs
   Ansible, the AWS CLI and the Session Manager plugin.
2. Spokes: deploy `cloudformation/spoke-role.yml` as a service-managed StackSet to the
   org or an OU (`HubAccountId`, `ControllerPrincipalArn` = the hub stack's `ControllerRoleArn`, `BucketName`).
3. In `~/.aws/config` on the controller, point each `spoke-*` profile at
   `role/AnsibleSsmAccess` in that account, with `credential_source = Ec2InstanceMetadata`.
