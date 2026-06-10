
#[billing_dashboard_view](https://datastudio.google.com/datasources/c7f4b535-3dd0-4aaa-bd2b-78f9718df9e2)
#[co_dashboard_view](https://datastudio.google.com/datasources/78dc2597-d8e7-40db-8fbb-f3b2c8271b6d)
#[co_recommendations_view](https://datastudio.google.com/datasources/c972e0f6-51e1-483c-8947-214b300d26a6)

# GCP Cost Optimization Dashboard Template (https://datastudio.google.com/reporting/6cf564a4-9c94-4cfd-becd-b9c770ee7aa2).

#variable "looker_template_report_id" {
#  description = "Looker Cost Optimization report ID"
#  default     = "6cf564a4-9c94-4cfd-becd-b9c770ee7aa2"
#}
#output "cost_optimization_template_link" {
#  description = "Pre-configured template link to automatically initialize, configure, and save your Cost Optimization Looker Studio Dashboard."
#  value = join("", [
#    "https://lookerstudio.google.com/reporting/create?",
#    "c.reportId=${var.looker_template_report_id}",
#
#    "&ds.ds118.connector=bigQuery",
#    "&ds.ds118.datasetId=${google_bigquery_dataset.cost_optimization.dataset_id}",
#    "&ds.ds118.projectId=${var.project_id}",
#    "&ds.ds118.refreshFields=false",
#    #"&ds.ds118.tableId=${google_bigquery_table.co_dashboard_view.table_id}",
#    "&ds.ds118.tableId=${google_bigquery_table.co_dashboard_data.table_id}",
#    "&ds.ds118.type=TABLE",
#
#    #"&ds.ds198.connector=bigQuery",
#    #"&ds.ds198.datasetId=${google_bigquery_dataset.cost_optimization.dataset_id}",
#    #"&ds.ds198.projectId=${var.project_id}",
#    #"&ds.ds198.refreshFields=false",
#    #"&ds.ds198.tableId=${google_bigquery_table.co_recommendations_view.table_id}",
#    #"&ds.ds198.type=TABLE",
#
#    "&ds.ds224.connector=bigQuery",
#    "&ds.ds224.datasetId=${google_bigquery_dataset.cost_optimization.dataset_id}",
#    "&ds.ds224.projectId=${var.project_id}",
#    "&ds.ds224.refreshFields=false",
#    #"&ds.ds224.tableId=${google_bigquery_table.billing_dashboard_view.table_id}",
#    "&ds.ds224.tableId=${google_bigquery_table.billing_dashboard_data.table_id}",
#    "&ds.ds224.type=TABLE",
#
#    "&r.reportName=Cost+Optimization+Dashboard",
#    #${replace(var.looker_studio_billboard_name, " ", "_")}",
#  ])
#}
# ds118 co_dashboard
# ds224 billing_dashboard
# ds198 co_recommendations

#output "looker_studio_auto_creation_url" {
#  description = "Single-click Looker Studio Linking API URL that automatically copies the template report and maps all data sources to your BigQuery views."
#  value = join("", [
#    "https://lookerstudio.google.com/reporting/create?",
#    "c.reportId=6cf564a4-9c94-4cfd-becd-b9c770ee7aa2",
#    "&r.reportName=Cost+Optimization+Dashboard",
#
#    "&ds.*.connector=bigQuery",
#    "&ds.*.datasetId=${var.dashboard_dataset_id}",
#    "&ds.*.projectId=${var.project_id}",
#    "&ds.*.refreshFields=false",
#    "&ds.*.type=VIEW",
#  ])
#}
