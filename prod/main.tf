# -------------------------------------------------------
# Package Lambda source code
# -------------------------------------------------------
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/lambda"
  output_path = "${path.module}/.build/ec2-scheduler.zip"
}

# -------------------------------------------------------
# Lambda Function
# -------------------------------------------------------
module "lambda_ec2_scheduler" {
  source  = "terraform-aws-modules/lambda/aws"
  version = "~> 7.0"

  function_name = "ec2-power-scheduler"
  description   = "Start/Stop EC2 instances tagged Project=${var.project_tag}"
  handler       = "index.handler"
  runtime       = "nodejs20.x"
  timeout       = 60

  create_package = false
  local_existing_package = data.archive_file.lambda_zip.output_path

  environment_variables = {
    PROJECT_TAG = var.project_tag
  }

  create_role = false
  lambda_role = aws_iam_role.lambda_ec2_scheduler.arn

  tags = {
    Project = var.project_tag
  }
}

# -------------------------------------------------------
# EventBridge Rule - Stop Instances (23:00 WIB / 16:00 UTC)
# -------------------------------------------------------
module "eventbridge_stop" {
  source  = "terraform-aws-modules/eventbridge/aws"
  version = "~> 3.0"

  create_bus  = false # use default bus
  create_role = false
  attach_policy = false

  rules = {
    ec2_stop_schedule = {
      description         = "Stop EC2 instances at 23:00 WIB (16:00 UTC)"
      schedule_expression = var.schedule_stop_cron
    }
  }

  targets = {
    ec2_stop_schedule = [
      {
        name  = "ec2-stop-lambda"
        arn   = module.lambda_ec2_scheduler.lambda_function_arn
        input = jsonencode({ action = "stop" })
      }
    ]
  }

  tags = {
    Project = var.project_tag
  }
}

# -------------------------------------------------------
# EventBridge Rule - Start Instances (09:00 WIB / 02:00 UTC)
# -------------------------------------------------------
module "eventbridge_start" {
  source  = "terraform-aws-modules/eventbridge/aws"
  version = "~> 3.0"

  create_bus  = false # use default bus
  create_role = false
  attach_policy = false

  rules = {
    ec2_start_schedule = {
      description         = "Start EC2 instances at 09:00 WIB (02:00 UTC)"
      schedule_expression = var.schedule_start_cron
    }
  }

  targets = {
    ec2_start_schedule = [
      {
        name  = "ec2-start-lambda"
        arn   = module.lambda_ec2_scheduler.lambda_function_arn
        input = jsonencode({ action = "start" })
      }
    ]
  }

  tags = {
    Project = var.project_tag
  }
}

# -------------------------------------------------------
# Lambda Permissions for EventBridge
# -------------------------------------------------------
resource "aws_lambda_permission" "allow_eventbridge_stop" {
  statement_id  = "AllowEventBridgeStop"
  action        = "lambda:InvokeFunction"
  function_name = module.lambda_ec2_scheduler.lambda_function_name
  principal     = "events.amazonaws.com"
  source_arn    = module.eventbridge_stop.eventbridge_rule_arns["ec2_stop_schedule"]
}

resource "aws_lambda_permission" "allow_eventbridge_start" {
  statement_id  = "AllowEventBridgeStart"
  action        = "lambda:InvokeFunction"
  function_name = module.lambda_ec2_scheduler.lambda_function_name
  principal     = "events.amazonaws.com"
  source_arn    = module.eventbridge_start.eventbridge_rule_arns["ec2_start_schedule"]
}
