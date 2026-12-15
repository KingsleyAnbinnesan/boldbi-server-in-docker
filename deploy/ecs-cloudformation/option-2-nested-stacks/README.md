# Option 2: nested CloudFormation stacks

This folder deploys the same Bold Reports setup as option 1. The resources are split across
four files so each one is shorter and easier to review:

| File | Creates |
| --- | --- |
| `main.yaml` | Master stack. Creates the three child stacks and passes values between them. |
| `platform.yaml` | Service Connect namespace, ECS cluster, log group, IAM roles and security groups |
| `alb.yaml` | Application Load Balancer, listeners, ten target groups and path rules |
| `services.yaml` | Ten task definitions and ten ECS services |

The child templates must be in S3 before the master stack starts. `deploy.sh` uploads them.

## Before you deploy

Follow the same preparation steps as option 1: the Secrets Manager secret, the database,
the ACM certificate, the VPC subnets and an S3 bucket.

## Deploy

```bash
cd deploy/ecs-cloudformation/option-2-nested-stacks
cp parameters.env.example parameters.env   # then edit every value
TEMPLATE_BUCKET=your-template-bucket AWS_REGION=us-east-1 ./deploy.sh
```

The script uploads the four files to `s3://<TEMPLATE_BUCKET>/boldbi-ecs-templates/`, then
creates the master stack `boldbi`. Run it again to update the stack.

After the stack finishes, create a DNS record for `ApplicationDomain` that points to the
`AlbDnsName` output.

## Why use nested stacks

- Each file is short enough to review in one sitting.
- A change to the load balancer rules touches `alb.yaml` only. CloudFormation updates only
  the stacks whose templates changed.
- The parameter list is the same as option 1 (see the option 1 README).

## Tradeoff

Nested stacks need the templates in S3. Option 1 needs one file in S3. Both options use
the same `deploy.sh` pattern, so the difference is only in how the files are organised.
