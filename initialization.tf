locals {
  cloud_init = var.initialization == "cloud-init"
  prefix     = split("/", var.network.cidr)[1]
  machine    = local.cloud_init && var.network.mode == "bridge" ? "q35" : null

  initialization = {
    for name, vm in var.vms : name => {
      cdrom = local.cloud_init ? [{
        device    = "cdrom"
        read_only = true
        driver    = { name = "qemu", type = "raw" }
        source    = { volume = { pool = var.pool, volume = libvirt_volume.seed[name].name } }
        target    = { bus = "sata", dev = "sda" }
      }] : []

      sys_info = local.cloud_init ? null : [{
        fw_cfg = {
          entry = [{
            name  = "opt/com.coreos/config"
            value = file(vm.init_file)
          }]
        }
      }]
    }
  }
}

resource "libvirt_cloudinit_disk" "seed" {
  for_each = local.cloud_init ? var.vms : {}
  name     = "${each.key}.iso"
  user_data = templatefile(each.value.init_file, {
    hostname    = each.key
    mac         = local.mac[each.key]
    ip          = each.value.ip
    prefix      = local.prefix
    gateway     = var.network.gateway
    nameservers = var.network.nameservers
  })
  meta_data = yamlencode({
    instance-id    = each.key
    local-hostname = each.key
  })
  network_config = yamlencode({
    version = 2
    ethernets = {
      primary = {
        match       = { macaddress = local.mac[each.key] }
        dhcp4       = false
        addresses   = ["${each.value.ip}/${local.prefix}"]
        routes      = [{ to = "0.0.0.0/0", via = var.network.gateway }]
        nameservers = { addresses = var.network.nameservers }
      }
    }
  })
}

resource "libvirt_volume" "seed" {
  for_each = libvirt_cloudinit_disk.seed
  pool     = var.pool
  name     = each.value.name
  target   = { format = { type = "raw" } }
  create   = { content = { url = each.value.path } }
}
