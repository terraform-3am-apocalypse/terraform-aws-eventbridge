# ========== EVENT BUS OUTPUTS ==========
output "event_bus_names" {
  description = "Map of custom event bus names"
  value = {
    for name, bus in aws_cloudwatch_event_bus.this :
    name => bus.name
  }
}

output "event_bus_arns" {
  description = "Map of custom event bus ARNs"
  value = {
    for name, bus in aws_cloudwatch_event_bus.this :
    name => bus.arn
  }
}

# ========== RULE OUTPUTS ==========
output "rule_names" {
  description = "Map of EventBridge rule names"
  value = {
    for name, rule in aws_cloudwatch_event_rule.this :
    name => rule.name
  }
}

output "rule_arns" {
  description = "Map of EventBridge rule ARNs"
  value = {
    for name, rule in aws_cloudwatch_event_rule.this :
    name => rule.arn
  }
}

# ========== SCHEDULE OUTPUTS ==========
output "schedule_arns" {
  description = "Map of EventBridge schedule ARNs"
  value = {
    for name, schedule in aws_scheduler_schedule.this :
    name => schedule.arn
  }
}

output "schedule_group_arns" {
  description = "Map of schedule group ARNs"
  value = {
    for name, group in aws_scheduler_schedule_group.this :
    name => group.arn
  }
}

# ========== PIPE OUTPUTS ==========
output "pipe_arns" {
  description = "Map of EventBridge pipe ARNs"
  value = {
    for name, pipe in aws_pipes_pipe.this :
    name => pipe.arn
  }
}

# ========== ARCHIVE OUTPUTS ==========
output "archive_arns" {
  description = "Map of EventBridge archive ARNs"
  value = {
    for name, archive in aws_cloudwatch_event_archive.this :
    name => archive.arn
  }
}

# ========== API DESTINATION OUTPUTS ==========
output "api_destination_arns" {
  description = "Map of API destination ARNs"
  value = {
    for name, dest in aws_cloudwatch_event_api_destination.this :
    name => dest.arn
  }
}

output "connection_arns" {
  description = "Map of EventBridge connection ARNs"
  value = {
    for name, conn in aws_cloudwatch_event_connection.this :
    name => conn.arn
  }
}