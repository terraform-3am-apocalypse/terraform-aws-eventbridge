# Terraform AWS EventBridge Module

A generic Terraform module to create EventBridge resources.
Works for ANY project!

## Features

- Custom Event Buses
- Event Rules (scheduled and event-driven)
- Multiple target types (Lambda, SQS, SNS, ECS, etc.)
- EventBridge Pipes (point-to-point)
- EventBridge Scheduler
- Schedule Groups
- API Destinations
- Event Archives
- Schema Discovery
- Cross-account access

## Usage

### Simple Scheduled Rule
```hcl
module "eventbridge" {
  source  = "terraform-3am-apocalypse/eventbridge/aws"
  version = "1.0.0"

  project_name = "my-project"
  environment  = "prod"

  rules = {
    "daily-job" = {
      schedule_expression = "cron(0 3 * * ? *)"
      targets = {
        "lambda" = {
          target_id = "lambda-target"
          arn       = module.lambda.function_arns["my-function"]
        }
      }
    }
  }
}