# Libvirt VM module

Use the repository root as a Terraform module for **new** x86_64 KVM guests.
Requires Terraform 1.3+ and dmacvicar/libvirt 0.9.9. The four previous module
paths have been removed. Existing state is outside the scope of this module.

| Guest initialization | Existing host bridge | Existing NAT network |
| --- | --- | --- |
| cloud-init | [bridge](examples/cloud-init-bridge/main.tf) | [NAT](examples/cloud-init-nat/main.tf) |
| Ignition | [bridge](examples/ignition-bridge/main.tf) | [NAT](examples/ignition-nat/main.tf) |

Each example is independent and reuses the same guest names. From one example
directory, set the provider URI for your host and inspect the plan.

```sh
cd examples/cloud-init-bridge
terraform init -backend=false
terraform validate
terraform plan -var='libvirt_uri=qemu:///system'
```

Before deployment, supply a compatible qcow2 backing image on the hypervisor,
an existing storage pool (default `default`), and unused static IPv4 addresses
outside DHCP allocation. Set the network name, CIDR, gateway and DNS servers.
The module derives each MAC from the last three IPv4 octets. It creates no
network or DHCP reservations. Add your own SSH public key to the guest
template for login. The examples contain no credentials.

The `vms` map keys are domain names. Memory is in MiB and disk capacities
are in bytes. Each VM gets a SCSI system overlay at least as large as the
base image (choose `disk` accordingly). Optional blank SCSI volumes follow
in list order. Keep generated `<vm>_<volume>` names unique and reserve
`system` for the boot disk. Outputs expose the VM inputs and extra volumes.

For cloud-init, `init_file` is a Terraform template with `hostname`, `mac`, `ip`,
`prefix`, `gateway` and `nameservers`. Cloud-init receives user data, metadata
and static network configuration on a SATA CD-ROM. Ignition receives the contents
of `init_file` unchanged via QEMU fw_cfg. The Ignition examples use `ip` only
to derive the MAC and leave hostname and networking to the guest. Treat plans, state and domain
XML as sensitive when supplying custom initialization data.
