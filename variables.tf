variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

# ================================================
# REST API GATEWAYS
# ================================================

variable "rest_apis" {
  description = "Map of REST API Gateways to create"
  type = map(object({
    description        = optional(string, "")
    endpoint_type      = optional(string, "REGIONAL")
    api_key_required   = optional(bool, false)
    binary_media_types = optional(list(string), [])

    # Custom domain
    domain_name           = optional(string, "")
    certificate_arn       = optional(string, "")
    route53_zone_id       = optional(string, "")
    create_route53_record = optional(bool, false)

    # Resources and methods
    resources = map(object({
      path_part   = string
      parent_path = optional(string, "")

      methods = map(object({
        http_method             = string
        authorization           = optional(string, "NONE")
        authorizer_id           = optional(string, "")
        api_key_required        = optional(bool, false)
        integration_type        = string
        integration_uri         = optional(string, "")
        integration_http_method = optional(string, "POST")
        request_parameters      = optional(map(bool), {})
        response_models         = optional(map(string), {})
        response_parameters     = optional(map(bool), {})
      }))
    }))

    # CORS
    cors_enabled       = optional(bool, false)
    cors_allow_origins = optional(list(string), ["*"])
    cors_allow_methods = optional(list(string), ["GET", "POST", "PUT", "DELETE", "OPTIONS"])
    cors_allow_headers = optional(list(string), ["Content-Type", "X-Amz-Date", "Authorization", "X-Api-Key"])

    # Stage
    stage_name          = string
    stage_description   = optional(string, "")
    cache_enabled       = optional(bool, false)
    cache_size          = optional(string, "0.5")
    throttle_burst_limit = optional(number, 5000)
    throttle_rate_limit  = optional(number, 10000)

    # Logging
    logging_level      = optional(string, "INFO")
    metrics_enabled    = optional(bool, true)
    data_trace_enabled = optional(bool, false)

    # API Keys
    api_keys = optional(map(object({
      description = optional(string, "")
      enabled     = optional(bool, true)
    })), {})

    # Usage plans
    usage_plans = optional(map(object({
      description          = optional(string, "")
      quota_limit          = optional(number, null)
      quota_period         = optional(string, "MONTH")
      throttle_burst_limit = optional(number, null)
      throttle_rate_limit  = optional(number, null)
      api_key_names        = optional(list(string), [])
    })), {})
  }))
  default = {}
}

# ================================================
# HTTP API GATEWAYS
# ================================================

variable "http_apis" {
  description = "Map of HTTP API Gateways to create"
  type = map(object({
    description   = optional(string, "")
    protocol_type = optional(string, "HTTP")

    # CORS
    cors_enabled       = optional(bool, false)
    cors_allow_origins = optional(list(string), ["*"])
    cors_allow_methods = optional(list(string), ["*"])
    cors_allow_headers = optional(list(string), ["*"])
    cors_max_age       = optional(number, 86400)

    # Custom domain
    domain_name           = optional(string, "")
    certificate_arn       = optional(string, "")
    route53_zone_id       = optional(string, "")
    create_route53_record = optional(bool, false)

    # Routes
    routes = map(object({
      route_key          = string
      integration_type   = string
      integration_uri    = string
      integration_method = optional(string, "POST")
      authorization_type = optional(string, "NONE")  # ✅ Added
      authorizer_id      = optional(string, "")       # ✅ Added
    }))

    # Stage
    stage_name        = string
    auto_deploy       = optional(bool, true)
    stage_description = optional(string, "")

    # Logging
    logging_level  = optional(string, "INFO")
    retention_days = optional(number, 7)

    # Throttling
    throttle_burst_limit = optional(number, 5000)
    throttle_rate_limit  = optional(number, 10000)
  }))
  default = {}
}

# ================================================
# AUTHORIZERS
# ================================================

variable "authorizers" {
  description = "Map of API Gateway authorizers"
  type = map(object({
    api_name              = string
    api_type              = string
    name                  = string
    type                  = string
    authorizer_uri        = optional(string, "")
    identity_source       = optional(string, "")
    authorizer_result_ttl = optional(number, 300)

    jwt_configuration = optional(object({
      audience = list(string)
      issuer   = string
    }), null)
  }))
  default = {}
}

variable "tags" {
  description = "Additional tags for all resources"
  type        = map(string)
  default     = {}
}