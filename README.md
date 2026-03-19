# Packer Windows Server 2025

Packer templates for building Windows Server 2025 VM images on VMware vSphere.

## Prerequisites

- [Packer](https://www.packer.io/) >= 1.9
- VMware vSphere environment with permissions to create VMs
- Windows Server 2025 ISO uploaded to a vSphere datastore

## Usage

1. Copy the example variables file and fill in your environment details:

   ```bash
   cp variables.pkrvars.hcl.example variables.pkrvars.hcl
   ```

2. Edit `variables.pkrvars.hcl` with your vCenter credentials, datastore, network, and ISO path.

3. Initialize and validate the template:

   ```bash
   packer init .
   packer validate -var-file=variables.pkrvars.hcl .
   ```

4. Build the image:

   ```bash
   packer build -var-file=variables.pkrvars.hcl .
   ```

## Structure

| Path | Description |
|------|-------------|
| `windows-server-2025.pkr.hcl` | Main Packer template (vsphere-iso builder) |
| `variables.pkrvars.hcl.example` | Example variables file |
| `http/autounattend.xml` | Windows unattended answer file |
| `scripts/configureWinRM.ps1` | WinRM HTTPS configuration for Ansible |
| `scripts/install-vmtools.ps1` | Silent VMware Tools installation |
| `scripts/install-updates.ps1` | Windows Update installation |
| `scripts/cleanup.ps1` | Temp file cleanup and Sysprep generalize |
| `floppy/` | Floppy content directory (reserved) |
