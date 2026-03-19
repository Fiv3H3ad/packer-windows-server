# cleanup.ps1
# Clean up temporary files and generalize the image with Sysprep.

$ErrorActionPreference = "Stop"

Write-Output "Starting cleanup..."

# Clear temporary directories
$tempPaths = @(
    "$env:LOCALAPPDATA\Temp\*",
    "$env:WINDIR\Temp\*",
    "$env:WINDIR\Logs\CBS\*.log",
    "$env:WINDIR\Logs\DISM\*.log",
    "C:\Windows\SoftwareDistribution\Download\*"
)

foreach ($path in $tempPaths) {
    Write-Output "Cleaning: $path"
    Remove-Item -Path $path -Recurse -Force -ErrorAction SilentlyContinue
}

# Clear Windows Update cache
Write-Output "Stopping Windows Update service..."
Stop-Service -Name wuauserv -Force -ErrorAction SilentlyContinue
Remove-Item -Path "C:\Windows\SoftwareDistribution\*" -Recurse -Force -ErrorAction SilentlyContinue
Start-Service -Name wuauserv -ErrorAction SilentlyContinue

# Run Disk Cleanup silently
Write-Output "Running Disk Cleanup..."
$cleanMgrKey = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches"
$subKeys = Get-ChildItem -Path $cleanMgrKey -ErrorAction SilentlyContinue
foreach ($subKey in $subKeys) {
    Set-ItemProperty -Path $subKey.PSPath -Name "StateFlags0001" -Value 2 -Type DWord -ErrorAction SilentlyContinue
}
Start-Process -FilePath "cleanmgr.exe" -ArgumentList "/sagerun:1" -Wait -NoNewWindow -ErrorAction SilentlyContinue

# Clear event logs
Write-Output "Clearing event logs..."
Get-EventLog -LogName * -ErrorAction SilentlyContinue | ForEach-Object {
    Clear-EventLog -LogName $_.Log -ErrorAction SilentlyContinue
}

# Optimize disk (defrag/trim)
Write-Output "Optimizing C: drive..."
Optimize-Volume -DriveLetter C -ReTrim -ErrorAction SilentlyContinue

# Zero out free space to reduce VMDK size
Write-Output "Zeroing free space for thin provisioning optimization..."
$filePath = "C:\zero.tmp"
$stream = [System.IO.File]::Create($filePath)
try {
    $buffer = New-Object byte[] (1MB)
    while ($true) {
        $stream.Write($buffer, 0, $buffer.Length)
    }
} catch {
    # Disk full is expected
} finally {
    $stream.Close()
    Remove-Item -Path $filePath -Force -ErrorAction SilentlyContinue
}

# Run Sysprep to generalize the image
Write-Output "Running Sysprep generalize..."
$sysprepPath = "$env:WINDIR\System32\Sysprep\sysprep.exe"
if (Test-Path $sysprepPath) {
    & $sysprepPath /generalize /oobe /shutdown /quiet
} else {
    Write-Warning "Sysprep not found at expected path."
}
