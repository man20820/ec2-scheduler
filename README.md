# EC2 Power Scheduler

Automatically stop and start EC2 instances on a schedule using AWS Lambda and EventBridge, managed with Terraform.

## Overview

This project creates:
- A **Lambda function** (Node.js 20) that stops/starts EC2 instances filtered by tag
- **EventBridge rules** that trigger the Lambda on a cron schedule
- **IAM role** with least-privilege permissions for the Lambda

### Schedule (Jakarta Time / WIB)

| Action | WIB Time | UTC Time | Cron (UTC) |
|--------|----------|----------|------------|
| Stop   | 23:00    | 16:00    | `cron(0 16 * * ? *)` |
| Start  | 09:00    | 02:00    | `cron(0 2 * * ? *)`  |

### Instance Filtering

The Lambda finds EC2 instances by the tag `Project=tes12345` (configurable via `project_tag` variable). It handles multiple instances automatically.

## Project Structure

```
.
├── main.tf                  # Lambda module, EventBridge modules, permissions
├── iam.tf                   # IAM role and policies for Lambda
├── providers.tf             # Terraform backend (S3) and AWS provider
├── variables.tf             # Input variables
├── outputs.tf               # Output values
├── terraform.tfvars.example # Example variable values
├── lambda/
│   └── index.mjs           # Lambda function source code (ES Module)
└── .gitignore
```

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.0
- AWS CLI configured with credentials that have permissions to create Lambda, EventBridge, and IAM resources
- An S3 bucket for Terraform state (already configured in `providers.tf`)
- EC2 instances tagged with `Project=tes12345` in `ap-southeast-3`

## Usage

### 1. Clone the repository

```bash
git clone <repo-url>
cd tf-lambda-ec2-scheduler
```

### 2. Create your tfvars file

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` if you need to change any values:

```hcl
aws_region          = "ap-southeast-3"
project_tag         = "tes12345"
schedule_stop_cron  = "cron(0 16 * * ? *)"  # 23:00 WIB
schedule_start_cron = "cron(0 2 * * ? *)"   # 09:00 WIB
```

### 3. Initialize Terraform

```bash
terraform init
```

### 4. Review the plan

```bash
terraform plan
```

### 5. Apply

```bash
terraform apply
```

Type `yes` when prompted.

## Verifying the Deployment

### Check EventBridge rules

```bash
aws events list-rules --region ap-southeast-3
aws events describe-rule --name "ec2-stop-schedule" --region ap-southeast-3
aws events describe-rule --name "ec2-start-schedule" --region ap-southeast-3
```

### Check Lambda function

```bash
aws lambda get-function --function-name ec2-power-scheduler --region ap-southeast-3
```

### Test Lambda manually

```bash
# Test stop action
aws lambda invoke --function-name ec2-power-scheduler \
  --payload '{"action":"stop"}' \
  --region ap-southeast-3 \
  output.json && cat output.json

# Test start action
aws lambda invoke --function-name ec2-power-scheduler \
  --payload '{"action":"start"}' \
  --region ap-southeast-3 \
  output.json && cat output.json
```

### Check Lambda logs

```bash
aws logs tail /aws/lambda/ec2-power-scheduler --region ap-southeast-3 --follow
```

## Variables

| Name | Description | Default |
|------|-------------|---------|
| `aws_region` | AWS region | `ap-southeast-3` |
| `project_tag` | EC2 tag value to filter instances | `tes12345` |
| `schedule_stop_cron` | Cron for stop (UTC) | `cron(0 16 * * ? *)` |
| `schedule_start_cron` | Cron for start (UTC) | `cron(0 2 * * ? *)` |

## Outputs

| Name | Description |
|------|-------------|
| `lambda_function_arn` | ARN of the Lambda function |
| `lambda_function_name` | Name of the Lambda function |
| `eventbridge_stop_rule_arn` | ARN of the stop schedule rule |
| `eventbridge_start_rule_arn` | ARN of the start schedule rule |

## Destroy

To remove all resources:

```bash
terraform destroy
```

## Notes

- The cron expressions use **UTC time**. Jakarta (WIB) is UTC+7.
- The Lambda uses AWS SDK v3 which is built into the `nodejs20.x` runtime — no `node_modules` needed.
- The `.mjs` extension enables native ES Module syntax (`import`/`export`).
- To target different instances, update the `project_tag` variable or add more tag filters in `lambda/index.mjs`.
