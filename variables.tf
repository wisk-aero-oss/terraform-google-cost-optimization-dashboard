variable "billing_export_dataset_id" {
  description = "Billing export dataset ID"
  type        = string
}
variable "organization_domain" {
  description = "GCP Organization domain"
  type        = string
}
variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

#variable "bigquery_labels" {
#  description = "Labels for BigQuery resources"
#  type        = map(string)
#  default     = {}
#}
variable "billing_table_id_prefix" {
  description = "Cost Optimization Billing table ID prefix"
  type        = string
  default     = "co_billing"
}
#variable "co_billing_data_table_id" {
#  description = "Cost Optimization Billing data table"
#  type        = string
#  default     = "co_billing_data"
#}
variable "cost_optimization_dataset_id" {
  description = "Cost Optimization dataset ID"
  type        = string
  default     = "cost_optimization_dashboard"
}
#variable "dashboard_table_id_prefix" {
#  description = "Cost Optimization table ID prefix"
#  type        = string
#  default     = "co_dashboard"
#}
variable "looker_template_report_id" {
  description = "Looker Cost Optimization report ID"
  type        = string
  default     = "6cf564a4-9c94-4cfd-becd-b9c770ee7aa2"
}
variable "pricing_table_id_prefix" {
  description = "Cost Optimization Pricing table ID prefix"
  type        = string
  default     = "co_pricing"
}
variable "recommendations_table_id_prefix" {
  description = "Cost Optimization Recommendations table ID prefix"
  type        = string
  default     = "co_recommendations"
}
variable "recommender_dataset_id" {
  description = "Recommender dataset ID"
  type        = string
  default     = "recommender"
}
variable "schedule" {
  description = "BigQuery query schedule"
  type        = string
  default     = "every 24 hours"
}
variable "service_account_id" {
  description = "Cost Optimization service account"
  type        = string
  default     = "cost-dashboard-sa"
}

variable "routines" {
  description = "A list of objects which include routine_id, routine_type, routine_language, definition_body, return_type, routine_description and arguments."
  type = map(object({
    definition_body_template = string, # template file
    description              = string,
    language                 = string,
    routine_id               = string,
    routine_type             = string,
    arguments = list(object({
      name          = string,
      data_type     = string,
      argument_kind = optional(string, "FIXED_TYPE"),
      mode          = optional(string),
    })),
    return_type = object({
      typeKind = string
      structType = optional(map(list(object({
        name = string
        type = map(string)
      }))))
    }),
  }))
  default = {
    "ItemSpec" = {
      definition_body_template = "function_itemspec.sql.tftpl"
      description              = "Extract fields from taxonomy data and sku description"
      language                 = "SQL"
      routine_id               = "ItemSpec"
      routine_type             = "SCALAR_FUNCTION"
      arguments = [
        {
          name      = "category"
          data_type = "STRING"
        },
        {
          name      = "service"
          data_type = "STRING"
        },
        {
          name      = "sku"
          data_type = "STRING"
        },
        {
          name      = "taxonomy"
          data_type = "STRING"
        },
      ]
      return_type = {
        typeKind = "STRUCT"
        structType = {
          fields = [
            {
              name = "pricing_category"
              type = { typeKind = "STRING" }
            },
            {
              name = "pricing_type"
              type = { typeKind = "STRING" }
            },
            {
              name = "pricing_sub_type"
              type = { typeKind = "STRING" }
            },
            {
              name = "pricing_usage_type"
              type = { typeKind = "STRING" }
            }
          ]
        }
      }
    }
    "Recategorize" = {
      definition_body_template = "function_recategorize.sql.tftpl"
      description              = "Extract 'Category' or re-categorize 'Category' from taxonomy data and sku description"
      language                 = "SQL"
      return_type              = { typeKind = "STRING" }
      routine_id               = "Recategorize"
      routine_type             = "SCALAR_FUNCTION"
      arguments = [
        {
          name      = "category"
          data_type = "STRING"
        },
        {
          name      = "service"
          data_type = "STRING"
        },
        {
          name      = "sku"
          data_type = "STRING"
        },
        {
          name      = "taxonomy"
          data_type = "STRING"
        },
      ]
    }
    "SubType" = {
      definition_body_template = "function_subtype.sql.tftpl"
      description              = "Extract SubType information from taxonomy data and sku description"
      language                 = "SQL"
      return_type              = { typeKind = "STRING" }
      routine_id               = "SubType"
      routine_type             = "SCALAR_FUNCTION"
      arguments = [
        {
          name      = "service"
          data_type = "STRING"
        },
        {
          name      = "sku"
          data_type = "STRING"
        },
        {
          name      = "taxonomy"
          data_type = "STRING"
        },
      ]
    }
    "Type" = {
      definition_body_template = "function_type.sql.tftpl"
      description              = "Extract Type information from taxonomy data and sku description."
      language                 = "SQL"
      return_type              = { typeKind = "STRING" }
      routine_id               = "SubType"
      routine_type             = "SCALAR_FUNCTION"
      arguments = [
        {
          name      = "service"
          data_type = "STRING"
        },
        {
          name      = "sku"
          data_type = "STRING"
        },
        {
          name      = "taxonomy"
          data_type = "STRING"
        },
      ]
    }
    "UsageType" = {
      definition_body_template = "function_usagetype.sql.tftpl"
      description              = "Extract UsageType information from taxonomy data"
      language                 = "SQL"
      return_type              = { typeKind = "STRING" }
      routine_id               = "UsageType"
      routine_type             = "SCALAR_FUNCTION"
      arguments = [
        {
          name      = "taxonomy"
          data_type = "STRING"
        }
      ]
    }
  }
}
