variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-southeast-3"
}

variable "project_tag" {
  description = "Tag value to filter EC2 instances"
  type        = string
  default     = "tes12345"
}

variable "schedule_stop_cron" {
  description = "Cron expression for stopping instances (UTC). 23:00 WIB = 16:00 UTC"
  type        = string
  default     = "cron(0 16 * * ? *)"
}

variable "schedule_start_cron" {
  description = "Cron expression for starting instances (UTC). 09:00 WIB = 02:00 UTC"
  type        = string
  default     = "cron(0 2 * * ? *)"
}
