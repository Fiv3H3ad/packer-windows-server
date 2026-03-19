# install-vmtools.ps1
# Install or update VMware Tools silently.

$ErrorActionPreference = "Stop"

Write-Output "Checking for VMware Tools installer..."

# VMware Tools is typically mounted on D:\ or E:\ by Packer's tools_upload_flavor
$searchPaths = @("D:\", "E:\", "C:\Windows\Temp")
$installer = $null

foreach ($path in $searchPaths) {
    $candidate = Join-Path $path "setup64.exe"
    if (Test-Path $candidate) {
        $installer = $candidate
        break
    }
    $candidate = Join-Path $path "setup.exe"
    if (Test-Path $candidate) {
        $installer = $candidate
        break
    }
}

if (-not $installer) {
    # Try the VMware Tools ISO mounted by vSphere
    $drives = Get-WmiObject -Class Win32_CDROMDrive | Select-Object -ExpandProperty Drive
    foreach ($drive in $drives) {
        $candidate = Join-Path $drive "setup64.exe"
        if (Test-Path $candidate) {
            $installer = $candidate
            break
        }
        $candidate = Join-Path $drive "setup.exe"
        if (Test-Path $candidate) {
            $installer = $candidate
            break
        }
    }
}

if ($installer) {
    Write-Output "Found VMware Tools installer at: $installer"
    Write-Output "Installing VMware Tools silently..."
    $process = Start-Process -FilePath $installer -ArgumentList '/S /v "/qn REBOOT=R"' -Wait -PassThru
    if ($process.ExitCode -eq 0 -or $process.ExitCode -eq 3010) {
        Write-Output "VMware Tools installed successfully (exit code: $($process.ExitCode))."
    } else {
        Write-Warning "VMware Tools installer exited with code: $($process.ExitCode)"
    }
} else {
    Write-Warning "VMware Tools installer not found. Skipping installation."
    Write-Output "VMware Tools may already be installed or will be installed via vSphere."
}
