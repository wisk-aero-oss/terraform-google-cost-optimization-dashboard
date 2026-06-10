
#[billing_dashboard_view](https://datastudio.google.com/datasources/c7f4b535-3dd0-4aaa-bd2b-78f9718df9e2)
#[co_dashboard_view](https://datastudio.google.com/datasources/78dc2597-d8e7-40db-8fbb-f3b2c8271b6d)
#[co_recommendations_view](https://datastudio.google.com/datasources/c972e0f6-51e1-483c-8947-214b300d26a6)

# GCP Cost Optimization Dashboard Template (https://datastudio.google.com/reporting/6cf564a4-9c94-4cfd-becd-b9c770ee7aa2).


# Reference https://developers.google.com/data-studio/integrate/linking-api#url_parameters

output "cost_optimization_template_link" {
  description = "Pre-configured template link to automatically initialize, configure, and save your Cost Optimization Looker Studio Dashboard."
  value = join("", [
    "https://lookerstudio.google.com/reporting/create?",
    "c.reportId=${var.looker_template_report_id}",

    ## Common parameters
    "&ds.*.datasetId=${google_bigquery_dataset.cost_optimization.dataset_id}",
    "&ds.*.projectId=${var.project_id}",
    "&ds.*.refreshFields=false",
    "&ds.*.type=CUSTOM_QUERY",

    # Cost Optimization Dashboard
    "&ds.ds118.connector=bigQuery",
    "&ds.ds118.datasourceName=${urlencode("[EXTERNAL] co_dashboard_view")}",
    "&ds.ds118.sql=${urlencode(templatefile("${path.module}/templates/co_dashboard_view.sql.tftpl",
      {
        billing_table_id = "`${var.project_id}.${google_bigquery_dataset.cost_optimization.dataset_id}.${var.billing_table_id_prefix}_data`"
        pricing_table_id = "`${var.project_id}.${google_bigquery_dataset.cost_optimization.dataset_id}.${var.pricing_table_id_prefix}_data`"
      }
    ))}",

    # Recommendations
    "&ds.ds198.connector=bigQuery",
    "&ds.ds198.datasourceName=${urlencode("[EXTERNAL] co_recommendations_view")}",
    "&ds.ds198.sql=${urlencode(templatefile("${path.module}/templates/co_recommendations_view.sql.tftpl",
      {
        table_id = "`${var.project_id}.${google_bigquery_dataset.cost_optimization.dataset_id}.${var.recommendations_table_id_prefix}_data`"
      }
    ))}",

    # Billing Dashboard
    "&ds.ds224.connector=bigQuery",
    "&ds.ds224.datasourceName=${urlencode("[EXTERNAL] billing_dashboard_view")}",
    "&ds.ds224.sql=${urlencode(templatefile("${path.module}/templates/billing_dashboard_view.sql.tftpl",
      {
        table_id = "`${var.project_id}.${var.billing_export_dataset_id}.${local.billing_standard_table_id}`"
      }
    ))}",

    "&r.reportName=${urlencode("GCP Cost Optimization Dashboard")}",
    #${replace(var.looker_studio_billboard_name, " ", "_")}",
  ])
}
