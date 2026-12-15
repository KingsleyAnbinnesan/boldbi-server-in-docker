#!/usr/bin/env bash
# Uploads the nested-stack templates to S3 and creates (or updates) the master stack.
# Usage: TEMPLATE_BUCKET=<your-bucket> AWS_REGION=<region> [STACK_NAME=boldbi] ./deploy.sh
set -euo pipefail
cd "$(dirname "$0")"

: "${TEMPLATE_BUCKET:?Set TEMPLATE_BUCKET to an S3 bucket you own}"
: "${AWS_REGION:?Set AWS_REGION, for example us-east-1}"
STACK_NAME="${STACK_NAME:-boldbi}"
TEMPLATE_PREFIX="boldbi-ecs-templates"
BASE_URL="https://${TEMPLATE_BUCKET}.s3.${AWS_REGION}.amazonaws.com/${TEMPLATE_PREFIX}"

aws s3 cp . "s3://${TEMPLATE_BUCKET}/${TEMPLATE_PREFIX}/" --recursive \
  --exclude "*" --include "*.yaml" --region "$AWS_REGION"

PARAMS_FILE="$(mktemp)"
trap 'rm -f "$PARAMS_FILE"' EXIT
python3 - "$BASE_URL" > "$PARAMS_FILE" <<'EOF'
import json, sys
params = []
for line in open("parameters.env"):
    line = line.strip()
    if line and not line.startswith("#"):
        key, _, value = line.partition("=")
        params.append({"ParameterKey": key, "ParameterValue": value})
params.append({"ParameterKey": "TemplatesBaseUrl", "ParameterValue": sys.argv[1]})
print(json.dumps(params))
EOF

ACTION=create
if aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$AWS_REGION" >/dev/null 2>&1; then
  ACTION=update
fi

aws cloudformation "${ACTION}-stack" \
  --stack-name "$STACK_NAME" \
  --region "$AWS_REGION" \
  --template-url "${BASE_URL}/main.yaml" \
  --parameters "file://$PARAMS_FILE" \
  --capabilities CAPABILITY_IAM
aws cloudformation wait "stack-${ACTION}-complete" --stack-name "$STACK_NAME" --region "$AWS_REGION"
echo "Stack ${STACK_NAME} ${ACTION} complete. Outputs:"
aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$AWS_REGION" \
  --query "Stacks[0].Outputs" --output table
