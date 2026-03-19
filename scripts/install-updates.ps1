# install-updates.ps1
# Install Windows updates during the Packer build.

$ErrorActionPreference = "Stop"

Write-Output "Installing NuGet package provider..."
Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force | Out-Null

Write-Output "Installing PSWindowsUpdate module..."
Install-Module -Name PSWindowsUpdate -Force -Confirm:$false | Out-Null

Write-Output "Searching for available Windows updates..."
$updates = Get-WindowsUpdate -AcceptAll -IgnoreReboot

if ($updates.Count -eq 0) {
    Write-Output "No updates available."
} else {
    Write-Output "Found $($updates.Count) update(s). Installing..."
    Install-WindowsUpdate -AcceptAll -IgnoreReboot -Confirm:$false
    Write-Output "Windows updates installed successfully."
}

Write-Output "Update installation complete."
