
#Create a GCP project and BQ datasets.
#Schedule BQ queries and data transfer jobs.
#Provision BQ access to the Datastudio dashboard.
#
#Recommender to BigQuery export

# 7 sql data/views to create
#   3 views
#   3 tables (data)
#   1 common functions

# verify dependencies
# delay between transfer jobs and views ?


locals {
  #billing_detailed_table_id = one([
  #  for t in data.google_bigquery_tables.billing_export.tables : t.table_id if strcontains(t.table_id, "billing_export_resource_v1")
  #])
  billing_pricing_table_id = "cloud_pricing_export"
  billing_standard_table_id = one([
    for t in data.google_bigquery_tables.billing_export.tables : t.table_id if strcontains(t.table_id, "billing_export_v1")
  ])
  #looker_service_agent_name = "service-org-${data.google_organization.self.org_id}@gcp-sa-datastudio.iam.gserviceaccount.com"
}

###----------------------------------------
### Ensure required services are enabled
###----------------------------------------
locals {
  services_required = toset([
    "bigquery.googleapis.com",
    "bigquerydatatransfer.googleapis.com",
  ])
}
resource "google_project_service" "self" {
  for_each                   = local.services_required
  project                    = var.project_id
  service                    = each.value
  disable_dependent_services = false
  disable_on_destroy         = false
}

# Service Account
# Optional for looker
# what is one with bigquery admin used for? transfer jobs
###-----------------------------------------------------
### 2. Service Account for Scheduled Queries Execution
###-----------------------------------------------------
resource "google_service_account" "dashboard_sa" {
  project      = var.project_id
  account_id   = var.service_account_id
  display_name = "Cost Optimization Dashboard Scheduled Query Executor"
  description  = "Service account that executes BigQuery daily scheduled queries for the Cost Optimization Dashboard."
  depends_on   = [google_project_service.self]
}

# 3. IAM Permissions for Service Account
# Grant Admin access on the dashboard project to create, query, and update BigQuery resources
resource "google_project_iam_member" "sa_bigquery_admin" {
  project = var.project_id
  role    = "roles/bigquery.admin"
  member  = "serviceAccount:${google_service_account.dashboard_sa.email}"
}

# If raw billing is in another project, grant Viewer permissions on that project
resource "google_project_iam_member" "sa_billing_viewer" {
  project = var.project_id
  role    = "roles/bigquery.dataViewer"
  member  = "serviceAccount:${google_service_account.dashboard_sa.email}"
}

# 4. Service Account impersonation for BigQuery Data Transfer Service (DTS)
# Allows the BigQuery Data Transfer Service Agent to act as the custom Service Account
resource "google_service_account_iam_member" "dts_impersonation" {
  service_account_id = google_service_account.dashboard_sa.name
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = "serviceAccount:service-${data.google_project.self.number}@gcp-sa-bigquerydatatransfer.iam.gserviceaccount.com"

  depends_on = [google_project_service.self]
}

###------------
### BigQuery
###------------
resource "google_bigquery_dataset" "cost_optimization" {
  #checkov:skip=CKV_GCP_81:CEK not needed
  dataset_id                 = var.cost_optimization_dataset_id
  description                = "Cost Optimization Dashboard dataset."
  friendly_name              = "Cost Optimization Dashboard dataset."
  location                   = data.google_bigquery_dataset.billing_export.location
  project                    = var.project_id
  delete_contents_on_destroy = false
  labels = {
    purpose = "gcp-cost-optimization-dashboard"
  }
  # merge var.bigquery_labels
  depends_on = [google_project_service.self]
}

# 6. Deploy UDF Common Helper Functions

resource "google_bigquery_routine" "routine" {
  for_each     = { for k, v in var.routines : k => v if k != "ItemSpec" }
  dataset_id   = google_bigquery_dataset.cost_optimization.dataset_id
  description  = each.value["description"]
  language     = each.value["language"]
  project      = var.project_id
  routine_id   = each.key
  routine_type = each.value["routine_type"]
  definition_body = templatefile("${path.module}/templates/${each.value["definition_body_template"]}",
    {
      dashboard_dataset_id = "${var.project_id}.${google_bigquery_dataset.cost_optimization.dataset_id}"
  })

  dynamic "arguments" {
    for_each = each.value["arguments"] != null ? each.value["arguments"] : []
    content {
      name          = arguments.value["name"]
      data_type     = jsonencode({ "typeKind" : arguments.value["data_type"] })
      mode          = arguments.value["mode"]
      argument_kind = arguments.value["argument_kind"]
    }
  }
  return_type = jsonencode(each.value["return_type"])
  depends_on  = [google_project_service.self]
  lifecycle {
    ignore_changes = [return_type]
  }
}
resource "google_bigquery_routine" "item_spec" {
  for_each     = { for k, v in var.routines : k => v if k == "ItemSpec" }
  dataset_id   = google_bigquery_dataset.cost_optimization.dataset_id
  description  = each.value["description"]
  language     = each.value["language"]
  project      = var.project_id
  routine_id   = each.key
  routine_type = each.value["routine_type"]
  definition_body = templatefile("${path.module}/templates/${each.value["definition_body_template"]}",
    {
      dashboard_dataset_id = "${var.project_id}.${google_bigquery_dataset.cost_optimization.dataset_id}"
  })

  dynamic "arguments" {
    for_each = each.value["arguments"] != null ? each.value["arguments"] : []
    content {
      name          = arguments.value["name"]
      data_type     = jsonencode({ "typeKind" : arguments.value["data_type"] })
      mode          = arguments.value["mode"]
      argument_kind = arguments.value["argument_kind"]
    }
  }
  return_type = jsonencode(each.value["return_type"])
  depends_on  = [google_bigquery_routine.routine]
}

### BigQuery Data Tables
#    query = templatefile("${path.module}/bigquery_view_templates/flattened_recommendations_view.sql.tftpl", {
#      recommendations_export_table = "${var.project_id}.${google_bigquery_dataset.rec_dashboard_dataset.dataset_id}.${google_bigquery_table.recommendations_export.table_id}",
#      asset_export_table           = "${var.project_id}.${google_bigquery_dataset.rec_dashboard_dataset.dataset_id}.${google_bigquery_table.asset_export_table.table_id}",
#      insights_export_table        = "${var.project_id}.${google_bigquery_dataset.rec_dashboard_dataset.dataset_id}.${google_bigquery_table.insights_export.table_id}",
#    })

# 7. Configure Scheduled Queries (Data Transfer Configurations)

# Scheduled Query 1: co_billing_data
resource "google_bigquery_data_transfer_config" "co_billing" {
  project                = var.project_id
  display_name           = "Cost Optimization - Billing Data Aggregator"
  location               = data.google_bigquery_dataset.billing_export.location
  data_source_id         = "scheduled_query"
  schedule               = var.schedule
  destination_dataset_id = google_bigquery_dataset.cost_optimization.dataset_id
  service_account_name   = google_service_account.dashboard_sa.email

  params = {
    query = templatefile("${path.module}/templates/co_billing_data.sql.tftpl", {
      billing_table = "`${var.project_id}.${var.billing_export_dataset_id}.${local.billing_standard_table_id}`"
    })
    # local.co_billing_sql
    destination_table_name_template = "${var.billing_table_id_prefix}_data"
    write_disposition               = "WRITE_TRUNCATE"
  }

  depends_on = [
    google_project_iam_member.sa_bigquery_admin,
    google_service_account_iam_member.dts_impersonation,
    google_bigquery_routine.item_spec,
  ]
}

# Scheduled Query 2: co_pricing_data
resource "google_bigquery_data_transfer_config" "co_pricing" {
  project                = var.project_id
  display_name           = "Cost Optimization - Pricing Data Aggregator"
  location               = data.google_bigquery_dataset.billing_export.location
  data_source_id         = "scheduled_query"
  schedule               = var.schedule
  destination_dataset_id = google_bigquery_dataset.cost_optimization.dataset_id
  service_account_name   = google_service_account.dashboard_sa.email

  params = {
    query = templatefile("${path.module}/templates/co_pricing_data.sql.tftpl", {
      dataset_id    = google_bigquery_dataset.cost_optimization.dataset_id
      pricing_table = "`${var.project_id}.${var.billing_export_dataset_id}.${local.billing_pricing_table_id}`"
    })
    destination_table_name_template = "${var.pricing_table_id_prefix}_data"
    write_disposition               = "WRITE_TRUNCATE"
  }

  depends_on = [
    google_project_iam_member.sa_bigquery_admin,
    google_service_account_iam_member.dts_impersonation,
    google_bigquery_routine.item_spec,
  ]
}
resource "google_organization_iam_member" "sa_recommender_exporter" {
  org_id = data.google_organization.self.org_id
  role   = "roles/recommender.exporter"
  # recommender.resources.export
  member = "serviceAccount:${google_service_account.dashboard_sa.email}"
}
resource "google_project_iam_member" "sa_viewer" {
  #checkov:skip=CKV_GCP_117:Change to custom role later
  project = var.project_id
  role    = "roles/viewer"
  member  = "serviceAccount:${google_service_account.dashboard_sa.email}"
}
# project: viewer  - billing.resourceCosts.get
# billing acc: billing.viewer  - billing.accounts.getSpendingInformation

## Make this optional
## Move to observability module and service account
resource "google_bigquery_dataset" "recommender" {
  #checkov:skip=CKV_GCP_81:CEK not needed
  project                    = var.project_id
  dataset_id                 = var.recommender_dataset_id
  friendly_name              = "GCP Recommender Recommendations Export"
  description                = "Contains raw tables populated by the automated Recommender Recommendations Export."
  location                   = data.google_bigquery_dataset.billing_export.location
  delete_contents_on_destroy = false

  depends_on = [
    google_project_service.self
  ]
}

resource "google_bigquery_data_transfer_config" "recommender_export" {
  # NOTE: takes at least 2 days for first export
  project = var.project_id
  #display_name           = "Cost Optimization - Raw Recommender Export"
  display_name           = "Recommender Export for ${var.organization_domain}"
  location               = data.google_bigquery_dataset.billing_export.location
  data_source_id         = "6063d10f-0000-2c12-a706-f403045e6250"
  destination_dataset_id = google_bigquery_dataset.recommender.dataset_id
  schedule               = var.schedule
  service_account_name   = google_service_account.dashboard_sa.email

  params = {
    organization_id = data.google_organization.self.org_id
  }

  depends_on = [
    google_project_iam_member.sa_bigquery_admin,
    google_service_account_iam_member.dts_impersonation,
    google_bigquery_dataset.recommender
  ]
}

# Scheduled Query 3: co_recommendations_data
resource "google_bigquery_data_transfer_config" "co_recommendations" {
  project                = var.project_id
  display_name           = "Cost Optimization - Recommendations Data Aggregator"
  location               = data.google_bigquery_dataset.billing_export.location
  data_source_id         = "scheduled_query"
  schedule               = var.schedule
  destination_dataset_id = google_bigquery_dataset.cost_optimization.dataset_id
  service_account_name   = google_service_account.dashboard_sa.email

  params = {
    query = templatefile("${path.module}/templates/co_recommendations_data.sql.tftpl", {
      recommendations_export_v2 = "`${var.project_id}.${google_bigquery_dataset.recommender.dataset_id}.recommendations_export`"
    })
    destination_table_name_template = "${var.recommendations_table_id_prefix}_data"
    write_disposition               = "WRITE_TRUNCATE"
  }

  depends_on = [
    google_bigquery_data_transfer_config.recommender_export,
    google_bigquery_routine.item_spec,
    google_project_iam_member.sa_bigquery_admin,
    google_service_account_iam_member.dts_impersonation,
  ]
}
