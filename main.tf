terraform {
  required_version = ">= 1.6"
  required_providers {
    google = {
      source = "hashicorp/google"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

locals {
  deployer = "serviceAccount:github-deployer@${var.project_id}.iam.gserviceaccount.com"
}

resource "google_compute_instance" "r2e" {
  name         = "r2e-vm"
  machine_type = "e2-medium"
  zone         = var.zone

  boot_disk {
    auto_delete = true
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2604-lts-amd64"
      size  = 10
      type  = "pd-balanced"
    }
  }

  network_interface {
    network = "default"
    access_config {}
  }

  metadata = {
    enable-oslogin = "TRUE"
    compose-yml    = file("${path.module}/docker-compose.yml")
  }

  metadata_startup_script = file("${path.module}/startup.sh")
}

resource "google_compute_instance_iam_member" "deployer_login" {
  project       = var.project_id
  zone          = var.zone
  instance_name = google_compute_instance.r2e.name
  role          = "roles/compute.osAdminLogin"
  member        = local.deployer
}

resource "google_compute_instance_iam_member" "deployer_viewer" {
  project       = var.project_id
  zone          = var.zone
  instance_name = google_compute_instance.r2e.name
  role          = "roles/compute.viewer"
  member        = local.deployer
}