locals {
  mac = {
    for name, vm in var.vms : name => format("52:54:00:%02x:%02x:%02x", slice(split(".", vm.ip), 1, 4)...)
  }
  disks = {
    for name, vm in var.vms : name => [
      for i, disk in concat([{ name = "system", disk = vm.disk }], vm.volumes) : {
        name   = "${name}_${disk.name}"
        disk   = disk.disk
        system = i == 0
      }
    ]
  }
  volumes = { for disk in flatten(values(local.disks)) : disk.name => disk }
}

resource "libvirt_volume" "disk" {
  for_each      = local.volumes
  name          = "${each.key}.qcow2"
  pool          = var.pool
  capacity      = each.value.disk
  capacity_unit = "bytes"
  target        = { format = { type = "qcow2" } }
  backing_store = each.value.system ? {
    path   = var.base_image
    format = { type = "qcow2" }
  } : null
}

resource "libvirt_domain" "vm" {
  for_each    = var.vms
  name        = each.key
  type        = "kvm"
  vcpu        = each.value.vcpu
  memory      = each.value.memory
  memory_unit = "MiB"
  cpu         = { mode = "host-passthrough" }
  os = {
    type         = "hvm"
    type_arch    = "x86_64"
    type_machine = local.machine
  }
  running   = true
  autostart = true
  sys_info  = local.initialization[each.key].sys_info

  devices = {
    controllers = [{ type = "scsi", model = "virtio-scsi", index = 0 }]
    # The optional SATA CD-ROM occupies sda.
    disks = concat([
      for i, disk in local.disks[each.key] : {
        device = "disk"
        driver = { name = "qemu", type = "qcow2" }
        source = { volume = { pool = var.pool, volume = libvirt_volume.disk[disk.name].name } }
        target = {
          bus = "scsi"
          dev = "sd${substr("abcdefghijklmnopqrstuvwxyz", i + length(local.initialization[each.key].cdrom), 1)}"
        }
      }
    ], local.initialization[each.key].cdrom)
    interfaces = [{
      mac   = { address = local.mac[each.key] }
      model = { type = "virtio" }
      source = {
        bridge  = var.network.mode == "bridge" ? { bridge = var.network.name } : null
        network = var.network.mode == "nat" ? { network = var.network.name } : null
      }
    }]
    graphics = [{ vnc = { auto_port = true } }]
    consoles = [{ source = { pty = { path = "" } }, target = { type = "serial", port = 0 } }]
  }
}

output "vms" {
  value = var.vms
}

output "volumes" {
  value = [for disk in local.volumes : { name = disk.name, disk = disk.disk } if !disk.system]
}
