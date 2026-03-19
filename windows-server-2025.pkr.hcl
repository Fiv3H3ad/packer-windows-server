packer {
  required_plugins {
    vsphere = {
      version = ">= 1.4.0"
      source  = "github.com/hashicorp/vsphere"
    }
    windows-update = {
      version = ">= 0.16.0"
      source  = "github.com/rgl/windows-update"
    }
  }
}

# ------------------------------------------------------------------------------
# Variables
# ------------------------------------------------------------------------------

variable "vcenter_server" {
  type        = string
  description = "vCenter Server FQDN or IP address."
}

variable "vcenter_username" {
  type        = string
  description = "vCenter username."
}

variable "vcenter_password" {
  type        = string
  description = "vCenter password."
  sensitive   = true
}

variable "datacenter" {
  type        = string
  description = "vSphere datacenter name."
}

variable "cluster" {
  type        = string
  description = "vSphere cluster name."
}

variable "datastore" {
  type        = string
  description = "vSphere datastore name."
}

variable "network" {
  type        = string
  description = "vSphere network (port group) name."
}

variable "iso_path" {
  type        = string
  description = "Datastore path to the Windows Server 2025 ISO (e.g. [datastore1] ISO/server.iso)."
}

variable "vm_name" {
  type        = string
  default     = "win2025-template"
  description = "Name of the VM to create."
}

variable "cpu" {
  type        = number
  default     = 4
  description = "Number of virtual CPUs."
}

variable "ram" {
  type        = number
  default     = 8192
  description = "Memory in megabytes."
}

variable "disk_size" {
  type        = number
  default     = 61440
  description = "Primary disk size in megabytes."
}

variable "winrm_password" {
  type        = string
  default     = "Administrator001"
  description = "Administrator password used during build for WinRM authentication."
  sensitive   = true
}

# ------------------------------------------------------------------------------
# Source: vSphere ISO
# ------------------------------------------------------------------------------

source "vsphere-iso" "windows-server-2025" {
  # vCenter connection
  vcenter_server      = var.vcenter_server
  username            = var.vcenter_username
  password            = var.vcenter_password
  insecure_connection = true

  # VM placement
  datacenter = var.datacenter
  cluster    = var.cluster
  datastore  = var.datastore

  # VM configuration
  vm_name              = var.vm_name
  guest_os_type        = "windows2019srvNext_64Guest"
  firmware             = "efi"
  CPUs                 = var.cpu
  RAM                  = var.ram
  RAM_reserve_all      = true
  disk_controller_type = ["pvscsi"]
  notes                = "Windows Server 2025 Standard - Built by Packer"

  storage {
    disk_size             = var.disk_size
    disk_thin_provisioned = true
  }

  network_adapters {
    network      = var.network
    network_card = "vmxnet3"
  }

  # ISO
  iso_paths = [var.iso_path]

  # Attach autounattend.xml and configureWinRM.ps1 as a CD
  cd_files = [
    "http/autounattend.xml",
    "scripts/configureWinRM.ps1"
  ]
  cd_label = "Scripts"

  # Floppy files
  floppy_files = [
    "scripts/configureWinRM.ps1"
  ]

  # Boot configuration
  boot_order = "disk,cdrom"
  boot_wait  = "3s"

  # WinRM communicator
  communicator   = "winrm"
  winrm_username = "Administrator"
  winrm_password = var.winrm_password
  winrm_port     = 5986
  winrm_use_ssl  = true
  winrm_insecure = true
  winrm_timeout  = "60m"

  # Do not remove CD/floppy media before shutdown
  remove_cdrom    = true
  convert_to_template = true

  shutdown_command = "shutdown /s /t 30 /f /d p:4:1 /c \"Packer build complete\""
  shutdown_timeout = "30m"
}

# ------------------------------------------------------------------------------
# Build
# ------------------------------------------------------------------------------

build {
  sources = ["source.vsphere-iso.windows-server-2025"]

  # Install Windows updates
  provisioner "powershell" {
    elevated_user     = "Administrator"
    elevated_password = var.winrm_password
    script            = "scripts/install-updates.ps1"
  }

  # Install / update VMware Tools
  provisioner "powershell" {
    elevated_user     = "Administrator"
    elevated_password = var.winrm_password
    script            = "scripts/install-vmtools.ps1"
  }

  # Cleanup and Sysprep
  provisioner "powershell" {
    elevated_user     = "Administrator"
    elevated_password = var.winrm_password
    script            = "scripts/cleanup.ps1"
  }
}
