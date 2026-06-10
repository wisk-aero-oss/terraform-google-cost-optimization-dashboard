
data "google_organization" "self" {
  domain = var.organization_domain
}

data "google_project" "self" {
  project_id = var.project_id
}

data "google_bigquery_dataset" "billing_export" {
  dataset_id = var.billing_export_dataset_id
  project    = var.project_id
}

data "google_bigquery_tables" "billing_export" {
  dataset_id = var.billing_export_dataset_id
  project    = var.project_id
}
