terraform {
  required_providers {
    libvirt = { source = "dmacvicar/libvirt", version = "0.9.9" }
  }
}

variable "libvirt_uri" {
  type    = string
  default = "qemu:///system"
}

provider "libvirt" {
  uri = var.libvirt_uri
}

module "vm" {
  source         = "../.."
  initialization = "cloud-init"
  base_image     = "/var/lib/libvirt/images/cloud-init.qcow2"
  network = {
    mode        = "bridge"
    name        = "br0"
    cidr        = "192.168.8.0/24"
    gateway     = "192.168.8.1"
    nameservers = ["192.168.8.1"]
  }
  vms = {
    web = {
      vcpu      = 2
      memory    = 2048
      disk      = 20 * 1024 * 1024 * 1024
      ip        = "192.168.8.10"
      init_file = "${path.module}/../cloud-init.yaml"
    }
    db = {
      vcpu      = 4
      memory    = 4096
      disk      = 30 * 1024 * 1024 * 1024
      ip        = "192.168.8.11"
      init_file = "${path.module}/../cloud-init.yaml"
      volumes = [
        { name = "data", disk = 50 * 1024 * 1024 * 1024 },
        { name = "logs", disk = 10 * 1024 * 1024 * 1024 }
      ]
    }
  }
}
