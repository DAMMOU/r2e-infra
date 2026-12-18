data "google_project" "this" {}

locals {
  apps = {
    backend  = "DAMMOU/r2e-backend"
    frontend = "DAMMOU/r2e-frontend"
  }
  wif_pool = "projects/${data.google_project.this.number}/locations/global/workloadIdentityPools/github-pool"
}

resource "google_service_account" "deployer" {
  for_each     = local.apps
  account_id   = "deployer-${each.key}"
  display_name = "GitHub deployer ${each.key}"
}

resource "google_service_account_iam_member" "wif" {
  for_each           = local.apps
  service_account_id = google_service_account.deployer[each.key].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${local.wif_pool}/attribute.repository/${each.value}"
}

resource "google_compute_instance_iam_member" "oslogin" {
  for_each      = local.apps
  project       = var.project_id
  zone          = var.zone
  instance_name = google_compute_instance.r2e.name
  role          = "roles/compute.osLogin"
  member        = "serviceAccount:${google_service_account.deployer[each.key].email}"
}

resource "google_compute_instance_iam_member" "viewer" {
  for_each      = local.apps
  project       = var.project_id
  zone          = var.zone
  instance_name = google_compute_instance.r2e.name
  role          = "roles/compute.viewer"
  member        = "serviceAccount:${google_service_account.deployer[each.key].email}"
}

resource "google_project_iam_member" "iap" {
  for_each = local.apps
  project  = var.project_id
  role     = "roles/iap.tunnelResourceAccessor"
  member   = "serviceAccount:${google_service_account.deployer[each.key].email}"
}
resource "google_project_iam_custom_role" "project_reader" {
  role_id     = "r2eProjectReader"
  title       = "R2E project metadata reader"
  description = "Lecture des métadonnées du projet, nécessaire à gcloud compute ssh"
  permissions = ["compute.projects.get"]
}

resource "google_project_iam_member" "project_reader" {
  for_each = local.apps
  project  = var.project_id
  role     = google_project_iam_custom_role.project_reader.id
  member   = "serviceAccount:${google_service_account.deployer[each.key].email}"
}