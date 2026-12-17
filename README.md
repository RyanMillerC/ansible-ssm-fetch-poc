# ansible-ssm-fetch-poc

Fetch one file from a Windows EC2 instance over `aws_ssm`, via a central S3 bucket.

## Setup
1. `ansible-galaxy collection install -r requirements.yml`
2. `~/.aws/config` profile `spoke-a` that assumes the spoke's access role (see IAM below).
3. The bucket policy allows the role (see IAM below). The Windows instance only needs SSM and network access to S3.
4. `cp inventory.example.yml inventory.yml` and replace the `CHANGE-ME` values. `inventory.yml` is gitignored, so real IDs stay out of the repo.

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

## Stand up / tear down
`cp env.example .env`, fill it in, then `./deploy.sh up` or `./deploy.sh down`.
`up` deploys the hub stack, then the spoke role into each profile in `SPOKE_PROFILES`.
`down` removes the spoke stacks, empties the bucket, then removes the hub stack.
It does not create the EC2 controller.
