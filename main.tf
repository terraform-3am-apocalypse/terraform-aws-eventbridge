terraform {
  required_version = ">= 1.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 4.0"
    }
  }
}

# ================================================
# REST API GATEWAY
# ================================================

resource "aws_api_gateway_rest_api" "this" {
  for_each = var.rest_apis

  name        = "${var.project_name}-${each.key}"
  description = each.value.description != "" ? each.value.description : "${var.project_name} ${each.key} REST API"

  binary_media_types = each.value.binary_media_types

  endpoint_configuration {
    types = [each.value.endpoint_type]
  }

  tags = merge(
    {
      Name        = "${var.project_name}-${each.key}"
      Environment = var.environment
      ManagedBy   = "Terraform"
    },
    var.tags
  )
}

# ================================================
# REST API RESOURCES
# ================================================

locals {
  rest_api_resources = flatten([
    for api_name, api in var.rest_apis : [
      for resource_name, resource in api.resources : {
        api_name      = api_name
        resource_name = resource_name
        path_part     = resource.path_part
        parent_path   = resource.parent_path
      }
    ]
  ])
}

resource "aws_api_gateway_resource" "this" {
  for_each = {
    for item in local.rest_api_resources :
    "${item.api_name}-${item.resource_name}" => item
  }

  rest_api_id = aws_api_gateway_rest_api.this[each.value.api_name].id
  parent_id   = each.value.parent_path == "" ? aws_api_gateway_rest_api.this[each.value.api_name].root_resource_id : aws_api_gateway_resource.this["${each.value.api_name}-${each.value.parent_path}"].id
  path_part   = each.value.path_part
}

# ================================================
# REST API METHODS
# ================================================

locals {
  rest_api_methods = flatten([
    for api_name, api in var.rest_apis : [
      for resource_name, resource in api.resources : [
        for method_name, method in resource.methods : {
          api_name                = api_name
          resource_name           = resource_name
          method_name             = method_name
          http_method             = method.http_method
          authorization           = method.authorization
          authorizer_id           = method.authorizer_id
          api_key_required        = method.api_key_required
          integration_type        = method.integration_type
          integration_uri         = method.integration_uri
          integration_http_method = method.integration_http_method
          request_parameters      = method.request_parameters
          response_models         = method.response_models
          response_parameters     = method.response_parameters
        }
      ]
    ]
  ])
}

resource "aws_api_gateway_method" "this" {
  for_each = {
    for item in local.rest_api_methods :
    "${item.api_name}-${item.resource_name}-${item.method_name}" => item
  }

  rest_api_id      = aws_api_gateway_rest_api.this[each.value.api_name].id
  resource_id      = aws_api_gateway_resource.this["${each.value.api_name}-${each.value.resource_name}"].id
  http_method      = each.value.http_method
  authorization    = each.value.authorization
  authorizer_id    = each.value.authorizer_id != "" ? each.value.authorizer_id : null
  api_key_required = each.value.api_key_required

  request_parameters = each.value.request_parameters
}

# ================================================
# REST API INTEGRATIONS
# ================================================

resource "aws_api_gateway_integration" "this" {
  for_each = {
    for item in local.rest_api_methods :
    "${item.api_name}-${item.resource_name}-${item.method_name}" => item
  }

  rest_api_id             = aws_api_gateway_rest_api.this[each.value.api_name].id
  resource_id             = aws_api_gateway_resource.this["${each.value.api_name}-${each.value.resource_name}"].id
  http_method             = aws_api_gateway_method.this[each.key].http_method
  type                    = each.value.integration_type
  uri                     = each.value.integration_uri
  integration_http_method = each.value.integration_type == "AWS_PROXY" ? each.value.integration_http_method : null
}

# ================================================
# REST API METHOD RESPONSES
# ================================================

resource "aws_api_gateway_method_response" "this" {
  for_each = {
    for item in local.rest_api_methods :
    "${item.api_name}-${item.resource_name}-${item.method_name}" => item
    if length(item.response_models) > 0 || length(item.response_parameters) > 0
  }

  rest_api_id         = aws_api_gateway_rest_api.this[each.value.api_name].id
  resource_id         = aws_api_gateway_resource.this["${each.value.api_name}-${each.value.resource_name}"].id
  http_method         = aws_api_gateway_method.this[each.key].http_method
  status_code         = "200"
  response_models     = each.value.response_models
  response_parameters = each.value.response_parameters
}

# ================================================
# CORS - OPTIONS METHOD
# ================================================

locals {
  cors_resources = flatten([
    for api_name, api in var.rest_apis : [
      for resource_name, resource in api.resources : {
        api_name           = api_name
        resource_name      = resource_name
        cors_allow_origins = api.cors_allow_origins
        cors_allow_methods = api.cors_allow_methods
        cors_allow_headers = api.cors_allow_headers
      }
    ] if api.cors_enabled
  ])
}

resource "aws_api_gateway_method" "cors" {
  for_each = {
    for item in local.cors_resources :
    "${item.api_name}-${item.resource_name}" => item
  }

  rest_api_id   = aws_api_gateway_rest_api.this[each.value.api_name].id
  resource_id   = aws_api_gateway_resource.this["${each.value.api_name}-${each.value.resource_name}"].id
  http_method   = "OPTIONS"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "cors" {
  for_each = {
    for item in local.cors_resources :
    "${item.api_name}-${item.resource_name}" => item
  }

  rest_api_id = aws_api_gateway_rest_api.this[each.value.api_name].id
  resource_id = aws_api_gateway_resource.this["${each.value.api_name}-${each.value.resource_name}"].id
  http_method = aws_api_gateway_method.cors[each.key].http_method
  type        = "MOCK"

  request_templates = {
    "application/json" = "{\"statusCode\": 200}"
  }
}

resource "aws_api_gateway_method_response" "cors" {
  for_each = {
    for item in local.cors_resources :
    "${item.api_name}-${item.resource_name}" => item
  }

  rest_api_id = aws_api_gateway_rest_api.this[each.value.api_name].id
  resource_id = aws_api_gateway_resource.this["${each.value.api_name}-${each.value.resource_name}"].id
  http_method = aws_api_gateway_method.cors[each.key].http_method
  status_code = "200"

  response_parameters = {
    "method.response.header.Access-Control-Allow-Headers" = true
    "method.response.header.Access-Control-Allow-Methods" = true
    "method.response.header.Access-Control-Allow-Origin"  = true
  }
}

resource "aws_api_gateway_integration_response" "cors" {
  for_each = {
    for item in local.cors_resources :
    "${item.api_name}-${item.resource_name}" => item
  }

  rest_api_id = aws_api_gateway_rest_api.this[each.value.api_name].id
  resource_id = aws_api_gateway_resource.this["${each.value.api_name}-${each.value.resource_name}"].id
  http_method = aws_api_gateway_method.cors[each.key].http_method
  status_code = aws_api_gateway_method_response.cors[each.key].status_code

  response_parameters = {
    "method.response.header.Access-Control-Allow-Headers" = "'${join(",", each.value.cors_allow_headers)}'"
    "method.response.header.Access-Control-Allow-Methods" = "'${join(",", each.value.cors_allow_methods)}'"
    "method.response.header.Access-Control-Allow-Origin"  = "'${join(",", each.value.cors_allow_origins)}'"
  }
}

# ================================================
# REST API DEPLOYMENT
# ================================================

resource "aws_api_gateway_deployment" "this" {
  for_each = var.rest_apis

  rest_api_id = aws_api_gateway_rest_api.this[each.key].id

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_rest_api.this[each.key],
      aws_api_gateway_resource.this,
      aws_api_gateway_method.this,
      aws_api_gateway_integration.this,
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [
    aws_api_gateway_method.this,
    aws_api_gateway_integration.this
  ]
}

# ================================================
# REST API STAGE
# ================================================

resource "aws_api_gateway_stage" "this" {
  for_each = var.rest_apis

  deployment_id = aws_api_gateway_deployment.this[each.key].id
  rest_api_id   = aws_api_gateway_rest_api.this[each.key].id
  stage_name    = each.value.stage_name
  description   = each.value.stage_description

  cache_cluster_enabled = each.value.cache_enabled
  cache_cluster_size    = each.value.cache_enabled ? each.value.cache_size : null

  tags = merge(
    {
      Name        = "${var.project_name}-${each.key}-${each.value.stage_name}"
      Environment = var.environment
      ManagedBy   = "Terraform"
    },
    var.tags
  )
}

# ================================================
# REST API STAGE SETTINGS
# ================================================

resource "aws_api_gateway_method_settings" "this" {
  for_each = var.rest_apis

  rest_api_id = aws_api_gateway_rest_api.this[each.key].id
  stage_name  = aws_api_gateway_stage.this[each.key].stage_name
  method_path = "*/*"

  settings {
    metrics_enabled    = each.value.metrics_enabled
    logging_level      = each.value.logging_level
    data_trace_enabled = each.value.data_trace_enabled

    throttling_burst_limit = each.value.throttle_burst_limit
    throttling_rate_limit  = each.value.throttle_rate_limit

    caching_enabled = each.value.cache_enabled
  }
}

# ================================================
# HTTP API GATEWAY
# ================================================

resource "aws_apigatewayv2_api" "this" {
  for_each = var.http_apis

  name          = "${var.project_name}-${each.key}"
  description   = each.value.description
  protocol_type = each.value.protocol_type

  dynamic "cors_configuration" {
    for_each = each.value.cors_enabled ? [1] : []
    content {
      allow_origins = each.value.cors_allow_origins
      allow_methods = each.value.cors_allow_methods
      allow_headers = each.value.cors_allow_headers
      max_age       = each.value.cors_max_age
    }
  }

  tags = merge(
    {
      Name        = "${var.project_name}-${each.key}"
      Environment = var.environment
      ManagedBy   = "Terraform"
    },
    var.tags
  )
}

# ================================================
# HTTP API INTEGRATIONS
# ================================================

locals {
  http_api_routes = flatten([
    for api_name, api in var.http_apis : [
      for route_name, route in api.routes : {
        api_name           = api_name
        route_name         = route_name
        route_key          = route.route_key
        integration_type   = route.integration_type
        integration_uri    = route.integration_uri
        integration_method = route.integration_method
        authorization_type = route.authorization_type  # ✅ Fixed
        authorizer_id      = route.authorizer_id        # ✅ Fixed
      }
    ]
  ])
}

resource "aws_apigatewayv2_integration" "this" {
  for_each = {
    for item in local.http_api_routes :
    "${item.api_name}-${item.route_name}" => item
  }

  api_id                 = aws_apigatewayv2_api.this[each.value.api_name].id
  integration_type       = each.value.integration_type
  integration_uri        = each.value.integration_uri
  integration_method     = each.value.integration_method
  payload_format_version = "2.0"
}

# ================================================
# HTTP API ROUTES
# ================================================

resource "aws_apigatewayv2_route" "this" {
  for_each = {
    for item in local.http_api_routes :
    "${item.api_name}-${item.route_name}" => item
  }

  api_id             = aws_apigatewayv2_api.this[each.value.api_name].id
  route_key          = each.value.route_key
  target             = "integrations/${aws_apigatewayv2_integration.this[each.key].id}"
  authorization_type = each.value.authorization_type  # ✅ Fixed
  authorizer_id      = each.value.authorizer_id != "" ? each.value.authorizer_id : null
}

# ================================================
# HTTP API STAGE
# ================================================

resource "aws_cloudwatch_log_group" "http_api" {
  for_each = var.http_apis

  name              = "/aws/apigateway/${var.project_name}-${each.key}"
  retention_in_days = each.value.retention_days

  tags = merge(
    {
      Name        = "${var.project_name}-${each.key}-logs"
      Environment = var.environment
      ManagedBy   = "Terraform"
    },
    var.tags
  )
}

resource "aws_apigatewayv2_stage" "this" {
  for_each = var.http_apis

  api_id      = aws_apigatewayv2_api.this[each.key].id
  name        = each.value.stage_name
  description = each.value.stage_description
  auto_deploy = each.value.auto_deploy

  default_route_settings {
    throttling_burst_limit = each.value.throttle_burst_limit
    throttling_rate_limit  = each.value.throttle_rate_limit
  }

  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.http_api[each.key].arn
    format = jsonencode({
      requestId      = "$context.requestId"
      ip             = "$context.identity.sourceIp"
      requestTime    = "$context.requestTime"
      httpMethod     = "$context.httpMethod"
      routeKey       = "$context.routeKey"
      status         = "$context.status"
      protocol       = "$context.protocol"
      responseLength = "$context.responseLength"
    })
  }

  tags = merge(
    {
      Name        = "${var.project_name}-${each.key}-${each.value.stage_name}"
      Environment = var.environment
      ManagedBy   = "Terraform"
    },
    var.tags
  )
}

# ================================================
# API KEYS (REST API only)
# ================================================

locals {
  rest_api_keys = flatten([
    for api_name, api in var.rest_apis : [
      for key_name, key in api.api_keys : {
        api_name    = api_name
        key_name    = key_name
        description = key.description
        enabled     = key.enabled
      }
    ]
  ])
}

resource "aws_api_gateway_api_key" "this" {
  for_each = {
    for item in local.rest_api_keys :
    "${item.api_name}-${item.key_name}" => item
  }

  name        = "${var.project_name}-${each.value.api_name}-${each.value.key_name}"
  description = each.value.description
  enabled     = each.value.enabled

  tags = merge(
    {
      Name        = "${var.project_name}-${each.value.api_name}-${each.value.key_name}"
      Environment = var.environment
      ManagedBy   = "Terraform"
    },
    var.tags
  )
}

# ================================================
# USAGE PLANS
# ================================================

locals {
  rest_usage_plans = flatten([
    for api_name, api in var.rest_apis : [
      for plan_name, plan in api.usage_plans : {
        api_name             = api_name
        plan_name            = plan_name
        description          = plan.description
        quota_limit          = plan.quota_limit
        quota_period         = plan.quota_period
        throttle_burst_limit = plan.throttle_burst_limit
        throttle_rate_limit  = plan.throttle_rate_limit
        api_key_names        = plan.api_key_names
      }
    ]
  ])
}

resource "aws_api_gateway_usage_plan" "this" {
  for_each = {
    for item in local.rest_usage_plans :
    "${item.api_name}-${item.plan_name}" => item
  }

  name        = "${var.project_name}-${each.value.api_name}-${each.value.plan_name}"
  description = each.value.description

  api_stages {
    api_id = aws_api_gateway_rest_api.this[each.value.api_name].id
    stage  = aws_api_gateway_stage.this[each.value.api_name].stage_name
  }

  dynamic "quota_settings" {
    for_each = each.value.quota_limit != null ? [1] : []
    content {
      limit  = each.value.quota_limit
      period = each.value.quota_period
    }
  }

  dynamic "throttle_settings" {
    for_each = each.value.throttle_burst_limit != null || each.value.throttle_rate_limit != null ? [1] : []
    content {
      burst_limit = each.value.throttle_burst_limit
      rate_limit  = each.value.throttle_rate_limit
    }
  }

  tags = merge(
    {
      Name        = "${var.project_name}-${each.value.api_name}-${each.value.plan_name}"
      Environment = var.environment
      ManagedBy   = "Terraform"
    },
    var.tags
  )
}

# ================================================
# USAGE PLAN KEYS
# ================================================

locals {
  usage_plan_keys = flatten([
    for item in local.rest_usage_plans : [
      for key_name in item.api_key_names : {
        key       = "${item.api_name}-${item.plan_name}-${key_name}"
        api_name  = item.api_name
        plan_name = item.plan_name
        key_name  = key_name
      }
    ]
  ])
}

resource "aws_api_gateway_usage_plan_key" "this" {
  for_each = {
    for item in local.usage_plan_keys :
    item.key => item
  }

  key_id        = aws_api_gateway_api_key.this["${each.value.api_name}-${each.value.key_name}"].id
  key_type      = "API_KEY"
  usage_plan_id = aws_api_gateway_usage_plan.this["${each.value.api_name}-${each.value.plan_name}"].id
}