terraform {
  required_version = ">= 1.3"
  required_providers {
    libvirt = { source = "dmacvicar/libvirt", version = "0.9.9" }
  }
}

variable "initialization" {
  type = string
  validation {
    condition     = contains(["cloud-init", "ignition"], var.initialization)
    error_message = "Choose cloud-init or ignition."
  }
}

variable "network" {
  type = object({
    mode        = string
    name        = string
    cidr        = string
    gateway     = string
    nameservers = list(string)
  })
  validation {
    condition     = contains(["bridge", "nat"], var.network.mode)
    error_message = "Choose bridge or nat."
  }
}

variable "pool" {
  type    = string
  default = "default"
}

variable "base_image" {
  type        = string
  description = "Absolute path to the backing qcow2 image on the libvirt host."
}

variable "vms" {
  type = map(object({
    vcpu      = number
    memory    = number
    ip        = string
    init_file = string
    disk      = number
    volumes = optional(list(object({
      name = string
      disk = number
    })), [])
  }))
}
