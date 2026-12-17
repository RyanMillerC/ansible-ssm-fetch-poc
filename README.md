# ansible-ssm-fetch-poc

Fetch one file from a Windows EC2 instance over `aws_ssm`, via a central S3 bucket.

## Setup
1. `ansible-galaxy collection install -r requirements.yml`
2. `~/.aws/config` profile `spoke-a` that assumes the spoke's access role
   (needs `ssm:StartSession` and S3 get/put/delete on the bucket).
3. Bucket policy allows that role. The Windows instance only needs SSM and network access to S3.
4. Edit `inventory.yml` (the `CHANGE-ME` values).

## Run
`ansible-playbook fetch.yml` writes `fetched/<instance-id>-hosts`.
