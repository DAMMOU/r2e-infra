terraform {
  required_version = ">= 1.6"

  backend "gcs" {
    bucket = "project-18e29d52-ab54-44af-838-tfstate"
    prefix = "r2e-infra"
  }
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
    deploy-script  = file("${path.module}/r2e-deploy.sh")
    sudoers        = "${join("\n", [for app, sa in google_service_account.deployer : "sa_${sa.unique_id} ALL=(root) NOPASSWD: /usr/local/bin/r2e-deploy ${app} *"])}\n"
    prometheus-yml = file("${path.module}/prometheus.yml")
    rules-yml      = file("${path.module}/rules.yml") 
  }

  metadata_startup_script = file("${path.module}/startup.sh")
}

