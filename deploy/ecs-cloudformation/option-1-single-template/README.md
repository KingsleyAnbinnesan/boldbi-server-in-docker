# Option 1: one CloudFormation template

This folder deploys Bold Reports on ECS Fargate from one file, `boldbi-ecs.yaml`.
The file creates every resource in one stack: the load balancer, the ten target groups,
the path rules, the ten task definitions and services, the IAM roles, the security groups,
the log group and the Service Connect namespace.

## What the template creates

- An internet-facing Application Load Balancer with HTTP redirecting to HTTPS.
- One target group and one service per container: idp-web, id-api, idp-ums, bi-web, bi-api,
  bi-jobs, bi-designer, bold-etl, bi-ai and boldbi-mcp-server.
- Path rules that match the nginx routes in `deploy/multiple-container/dedicated-storage/s3/default.conf`.
  The default route goes to idp-web.
- Service Connect names such as `bi-web-service:6004`. The container URLs in the task
  definitions keep working without change.
- Environment variables and secret references taken from the S3 task definitions in
  `deploy/ecs-deployment-manifest/multi container/s3/`.

## Before you deploy

1. Create the Secrets Manager secret. It needs four keys:
   `BOLD_SERVICES_AWS_ACCESS_KEY_ID`, `BOLD_SERVICES_AWS_SECRET_ACCESS_KEY`,
   `BOLD_SERVICES_DB_PASSWORD` and `BOLD_SERVICES_USER_PASSWORD`.
2. Create the database. The template does not create one.
3. Request an ACM certificate for `ApplicationDomain` in the same region.
4. Have a VPC with two public subnets (load balancer) and two private subnets (ECS tasks) in
   different Availability Zones. Private subnets need a route to the internet (NAT gateway) so
   Fargate can pull the images.
5. Have an S3 bucket for the uploaded template.

## Deploy

```bash
cd deploy/ecs-cloudformation/option-1-single-template
cp parameters.env.example parameters.env   # then edit every value
TEMPLATE_BUCKET=your-template-bucket AWS_REGION=us-east-1 ./deploy.sh
```

The script uploads the template to S3, then creates the stack `boldbi`. Run it again to update
the stack. It waits for the stack to finish and prints the outputs.

When the stack finishes, create a DNS record for `ApplicationDomain` that points to the
`AlbDnsName` output.

## Parameters

| Name | Purpose |
| --- | --- |
| `VpcId`, `PublicSubnetIds`, `PrivateSubnetIds` | Network layout |
| `CertificateArn` | HTTPS certificate |
| `ApplicationDomain` | Public host name, without `https://` |
| `ImageTag` | Bold Reports image tag for all services |
| `DesiredCount` | Tasks per service |
| `BucketName`, `RootFolderName` | S3 storage settings |
| `DbType`, `DbHost`, `DbPort`, `DbName`, `DbUser`, `DbMaintenanceDb` | Database settings |
| `UserEmail` | First administrator |
| `SecretArn` | Secrets Manager secret with the four keys above |

`DbType` accepts `postgresql`, `mysql` or `mssql`. Check the letter case against the
Bold Reports documentation before the first deploy.

## Checks

- `cfn-lint` runs on the template with no findings.
- The template contains the same 201 environment variables as the S3 task definitions.
- The template size is 57,964 bytes. That is over the 51,200-byte limit for a direct
  template body, so `deploy.sh` uploads it to S3 first.
