output "lambda_function_arn" {
  description = "ARN of the EC2 scheduler Lambda function"
  value       = module.lambda_ec2_scheduler.lambda_function_arn
}

output "lambda_function_name" {
  description = "Name of the EC2 scheduler Lambda function"
  value       = module.lambda_ec2_scheduler.lambda_function_name
}

output "eventbridge_stop_rule_arn" {
  description = "ARN of the EventBridge rule for stopping instances"
  value       = module.eventbridge_stop.eventbridge_rule_arns["ec2_stop_schedule"]
}

output "eventbridge_start_rule_arn" {
  description = "ARN of the EventBridge rule for starting instances"
  value       = module.eventbridge_start.eventbridge_rule_arns["ec2_start_schedule"]
}
