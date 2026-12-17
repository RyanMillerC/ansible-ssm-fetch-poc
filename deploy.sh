#!/usr/bin/env bash
# Stand up or tear down the POC stacks: ./deploy.sh up|down
# Settings come from the environment or an optional .env (see env.example).
set -euo pipefail
cd "$(dirname "$0")"
if [ -f .env ]; then set -a; . ./.env; set +a; fi

for name in AWS_REGION ORG_ID BUCKET_NAME SPOKE_PROFILES; do
  : "${!name:?set $name (see env.example)}"
done
STACK_PREFIX=${STACK_PREFIX:-ansible-ssm}
HUB_STACK=$STACK_PREFIX-hub
SPOKE_STACK=$STACK_PREFIX-spoke

# aws_as <profile or empty> <aws args...>
aws_as() { local profile=$1; shift; aws ${profile:+--profile "$profile"} --region "$AWS_REGION" "$@"; }
hub() { aws_as "${HUB_PROFILE:-}" "$@"; }

up() {
  hub cloudformation deploy \
    --stack-name "$HUB_STACK" \
    --template-file cloudformation/hub.yml \
    --capabilities CAPABILITY_NAMED_IAM \
    --no-fail-on-empty-changeset \
    --parameter-overrides \
      OrgId="$ORG_ID" \
      BucketName="$BUCKET_NAME"

  local hub_account controller_arn
  hub_account=$(hub sts get-caller-identity \
    --query Account \
    --output text)
  controller_arn=$(hub cloudformation describe-stacks \
    --stack-name "$HUB_STACK" \
    --query "Stacks[0].Outputs[?OutputKey=='ControllerRoleArn'].OutputValue" \
    --output text)

  for profile in $SPOKE_PROFILES; do
    aws_as "$profile" cloudformation deploy \
      --stack-name "$SPOKE_STACK" \
      --template-file cloudformation/spoke-role.yml \
      --capabilities CAPABILITY_NAMED_IAM \
      --no-fail-on-empty-changeset \
      --parameter-overrides \
        HubAccountId="$hub_account" \
        ControllerPrincipalArn="$controller_arn" \
        BucketName="$BUCKET_NAME"
  done
}

down() {
  for profile in $SPOKE_PROFILES; do
    aws_as "$profile" cloudformation delete-stack --stack-name "$SPOKE_STACK"
    aws_as "$profile" cloudformation wait stack-delete-complete --stack-name "$SPOKE_STACK"
  done

  # a non-empty bucket blocks stack deletion, and the plugin can leave objects behind
  if hub s3api head-bucket --bucket "$BUCKET_NAME" 2>/dev/null; then
    hub s3 rm "s3://$BUCKET_NAME" --recursive
  fi

  hub cloudformation delete-stack --stack-name "$HUB_STACK"
  hub cloudformation wait stack-delete-complete --stack-name "$HUB_STACK"
}

case ${1:-} in
  up) up ;;
  down) down ;;
  *) echo "usage: $0 up|down" >&2; exit 2 ;;
esac
