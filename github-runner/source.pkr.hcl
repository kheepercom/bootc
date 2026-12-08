// Builds on Ubuntu's cloud image under QEMU, in place of runner-images' Azure
// and AWS sources.
variable "cpus" {
  type = number
}
variable "password" {
  type      = string
  sensitive = true
}

source "qemu" "image" {
  iso_url            = "https://cloud-images.ubuntu.com/releases/resolute/release/ubuntu-26.04-server-cloudimg-amd64.img"
  iso_checksum       = "file:https://cloud-images.ubuntu.com/releases/resolute/release/SHA256SUMS"
  disk_image         = true
  disk_size          = "150G"
  disk_interface     = "virtio-scsi"
  disk_discard       = "unmap"
  disk_detect_zeroes = "unmap"
  format             = "qcow2"
  machine_type       = "q35"
  accelerator        = "kvm"
  cpu_model          = "host"
  cpus               = var.cpus
  memory             = 16384
  net_device         = "virtio-net"
  headless           = true
  cd_label           = "cidata"
  cd_content = {
    "meta-data" = ""
    "user-data" = <<-EOT
      #cloud-config
      ssh_pwauth: true
      users:
        - name: packer
          plain_text_passwd: ${var.password}
          lock_passwd: false
          shell: /bin/bash
          sudo: ALL=(ALL) NOPASSWD:ALL
    EOT
  }
  ssh_username     = "packer"
  ssh_password     = var.password
  ssh_timeout      = "30m"
  shutdown_command = "sudo sh -c 'userdel -rf packer; shutdown -P now'"
  output_directory = "output"
  vm_name          = "image.qcow2"
}
