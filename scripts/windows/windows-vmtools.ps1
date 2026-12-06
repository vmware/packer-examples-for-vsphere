<#
    .DESCRIPTION
    Installs VMware Tools and runs re-attempts if the services fail on the first attempt.

    .SYNOPSIS
    - Packer requires that the VMware Tools service is running.
    - If the VMware Tools service fails to start, the script initiates a reinstallation.
#>

param (
  [string]$SetupPath = "E:",
  [int]$MaxRetries = 5,
  [int]$RetryInterval = 2
)

$ErrorActionPreference = "Stop"
$VMToolsName = "VMware Tools"
$VMToolsServiceName = "VMTools"

Function Get-VMToolsInstall {
  $registryPaths = @(
    "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall",
    "HKLM:\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Uninstall"
  )
  foreach ($path in $registryPaths) {
    try {
      if (Get-ChildItem $path -ErrorAction Stop | Where-Object { $_.GetValue("DisplayName") -like "*$VMToolsName*" }) {
        return $true
      }
    } catch {
      Write-Warning ("Failed to access registry path: {0}. {1}" -f $path, $_)
    }
  }

  return $false
}

Function Get-VMToolsService {
  param (
    [int]$MaxRetries,
    [int]$RetryInterval
  )

  Write-Host "Checking $VMToolsName service status..."
  for ($i = 0; $i -lt $MaxRetries; $i++) {
    Start-Sleep -Seconds $RetryInterval
    try {
      $Service = Get-Service $VMToolsServiceName -ErrorAction Stop
      if ($Service.Status -eq "Running") {
        Write-Host "$VMToolsName service is in a running state."
        return $true
      }
    } catch {
      Write-Warning ("Failed to get service status: {0}" -f $_)
    }
  }
  return $false
}

Function Install-VMTool {
  param (
    [string]$SetupPath,
    [string]$Arguments
  )

  $setupFile = ""
  if (Test-Path "$SetupPath\setup.exe") {
    $setupFile = "$SetupPath\setup.exe"
  } elseif (Test-Path "$SetupPath\setup64.exe") {
    $setupFile = "$SetupPath\setup64.exe"
  } else {
    Write-Warning "Neither setup.exe nor setup64.exe found in $SetupPath"
    return $false
  }

  Write-Host "Installing $VMToolsName using $setupFile..."
  try {
    Start-Process -FilePath $setupFile -ArgumentList $Arguments -Wait
    return $true
  } catch {
    Write-Warning ("Failed to install {0}: {1}" -f $VMToolsName, $_)
    return $false
  }
}

Function Uninstall-VMTool {
  try {
    $GUID = (Get-ItemProperty -Path "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*", "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*" -ErrorAction Stop | Where-Object { $_.DisplayName -Like "*$VMToolsName*" }).PSChildName
    foreach ($id in @($GUID)) {
      Start-Process -FilePath msiexec.exe -ArgumentList "/X $id /quiet /norestart" -Wait
    }
    return $true
  } catch {
    Write-Warning ("Failed to uninstall {0}: {1}" -f $VMToolsName, $_)
    return $false
  }
}

# The first installation can report success without registering a running service, for example when the
# installer schedules a reboot to replace drivers that are in use. Reinstall until the service is running.
$MaxAttempts = 3
for ($attempt = 1; $attempt -le $MaxAttempts; $attempt++) {
  if (Get-VMToolsInstall) {
    if (Get-VMToolsService -MaxRetries $MaxRetries -RetryInterval $RetryInterval) {
      Write-Host "$VMToolsName is installed and the service is running."
      exit 0
    }
    Write-Host "$VMToolsName is installed but the service is not running. Uninstalling (attempt $attempt of $MaxAttempts)..."
    if (-not (Uninstall-VMTool)) {
      exit 1
    }
  } else {
    Write-Host "$VMToolsName is not installed. Proceeding with installation (attempt $attempt of $MaxAttempts)..."
  }

  if (Install-VMTool -SetupPath $SetupPath -Arguments '/s /v "/qb REBOOT=R"') {
    Write-Host "$VMToolsName installer completed."
  } else {
    Write-Warning "Failed to install $VMToolsName"
  }
}

# Check if VMware Tools service is running after the final attempt
if (Get-VMToolsService -MaxRetries $MaxRetries -RetryInterval $RetryInterval) {
  Write-Host "$VMToolsName service is running."
  exit 0
}
Write-Warning "$VMToolsName service is not running"
exit 1
