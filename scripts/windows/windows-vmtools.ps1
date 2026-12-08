# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

<#
    .SYNOPSIS
    Installs VMware Tools and retries until its service is running.

    .DESCRIPTION
    Packer needs the VMware Tools service to report the IP address of the virtual machine. If the
    service doesn't run after an installation, the script uninstalls VMware Tools and installs it again,
    up to three times. It exits with an error if the service still isn't running.

    The VMware Tools setup is found by searching every drive, because the drive letter changes with the
    CD-ROM order. A drive matches only when it contains the VMware Tools directory, so the Windows
    installation media is skipped even though it also has setup.exe. Pass -SetupPath to use a specific
    directory instead.

    The script writes a transcript to C:\Windows\Temp\packer-windows-vmtools.log, which the Ansible clean
    role removes at the end of the build.
#>

param (
    [string]$SetupPath = "",
    [int]$MaxRetries = 5,
    [int]$RetryInterval = 2
)

$ErrorActionPreference = "Stop"
# The functions write messages to the information stream so that they return only $true or $false.
$InformationPreference = "Continue"
$VMToolsName = "VMware Tools"
$VMToolsServiceName = "VMTools"
# Present on the VMware Tools media and absent from the Windows installation media.
$VMToolsMarker = "Program Files\VMware\VMware Tools"

Function Get-VMToolsProductCode {
    $registryPaths = @(
        "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall",
        "HKLM:\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Uninstall"
    )
    $productCodes = foreach ($path in $registryPaths) {
        try {
            Get-ChildItem $path -ErrorAction Stop | Where-Object { $_.GetValue("DisplayName") -like "*$VMToolsName*" } | ForEach-Object { $_.PSChildName }
        } catch {
            Write-Warning ("Failed to access registry path: {0}. {1}" -f $path, $_)
        }
    }

    # The same product can be listed under both registry paths.
    return $productCodes | Sort-Object -Unique
}

Function Get-VMToolsService {
    param (
        [int]$MaxRetries,
        [int]$RetryInterval
    )

    Write-Information "Checking $VMToolsName service status..."
    for ($i = 1; $i -le $MaxRetries; $i++) {
        Start-Sleep -Seconds $RetryInterval
        try {
            $Service = Get-Service $VMToolsServiceName -ErrorAction Stop
            if ($Service.Status -eq "Running") {
                Write-Information "$VMToolsName service is in a running state."
                return $true
            }
            Write-Warning ("{0} service is {1} (attempt {2} of {3})." -f $VMToolsName, $Service.Status, $i, $MaxRetries)
        } catch {
            Write-Warning ("Failed to get service status (attempt {0} of {1}): {2}" -f $i, $MaxRetries, $_)
        }
    }
    return $false
}

# Prefers setup.exe on any VMware Tools drive before setup64.exe.
Function Find-VMToolsSetup {
    param (
        [string]$SetupPath
    )

    # An explicit path is an override, so the other drives are not searched.
    $roots = if ($SetupPath) {
        @($SetupPath)
    } else {
        @(Get-PSDrive -PSProvider FileSystem | ForEach-Object { $_.Root })
    }

    # The Windows installation disc has its own setup.exe. Require the Tools directory first.
    $directories = foreach ($root in $roots) {
        $directory = $root.TrimEnd('\', '/')
        if (Test-Path -Path "$directory\$VMToolsMarker") {
            $directory
        }
    }

    foreach ($name in @("setup.exe", "setup64.exe")) {
        foreach ($directory in $directories) {
            $candidate = "$directory\$name"
            if (Test-Path -Path $candidate) {
                return $candidate
            }
        }
    }
    return $null
}

Function Install-VMTool {
    param (
        [string]$SetupFile,
        [string]$Arguments
    )

    Write-Information "Installing $VMToolsName using $SetupFile..."
    try {
        $process = Start-Process -FilePath $SetupFile -ArgumentList $Arguments -Wait -PassThru
    } catch {
        Write-Warning ("Failed to install {0}: {1}" -f $VMToolsName, $_)
        return $false
    }

    # 3010 means that the installation succeeded and a restart is required.
    if ($process.ExitCode -notin 0, 3010) {
        Write-Warning ("{0} setup exited with code {1}." -f $VMToolsName, $process.ExitCode)
        return $false
    }
    return $true
}

Function Uninstall-VMTool {
    param (
        [string[]]$ProductCode
    )

    foreach ($code in $ProductCode) {
        Write-Information "Uninstalling $VMToolsName $code..."
        $process = Start-Process -FilePath msiexec.exe -ArgumentList "/X $code /quiet /norestart" -Wait -PassThru
        if ($process.ExitCode -notin 0, 3010) {
            throw ("Failed to uninstall {0} {1}: msiexec exited with code {2}." -f $VMToolsName, $code, $process.ExitCode)
        }
    }
}

# The transcript helps to diagnose a failed first logon command. A failure to start it doesn't stop the script.
try {
    Start-Transcript -Path "$env:SystemRoot\Temp\packer-windows-vmtools.log" -Append | Out-Null
    $transcribing = $true
} catch {
    Write-Warning ("Failed to start the transcript: {0}" -f $_)
    $transcribing = $false
}

try {
    $setupFile = Find-VMToolsSetup -SetupPath $SetupPath
    if (-not $setupFile) {
        throw "VMware Tools setup was not found on any drive."
    }

    # The first installation can report success without registering a running service, for example when the
    # installer schedules a reboot to replace drivers that are in use. Reinstall until the service is running.
    $MaxAttempts = 3
    $installed = $false
    for ($attempt = 1; $attempt -le $MaxAttempts; $attempt++) {
        $productCodes = @(Get-VMToolsProductCode)

        if ($productCodes.Count -gt 0) {
            if (Get-VMToolsService -MaxRetries $MaxRetries -RetryInterval $RetryInterval) {
                Write-Information "$VMToolsName is already installed and running."
                exit 0
            }

            Write-Information "$VMToolsName service is not running. Uninstalling and reinstalling..."
            Uninstall-VMTool -ProductCode $productCodes
        } else {
            Write-Information "$VMToolsName is not installed. Proceeding with installation..."
        }

        if (-not (Install-VMTool -SetupFile $setupFile -Arguments '/s /v "/qb REBOOT=R"')) {
            Write-Warning ("Failed to install {0} (attempt {1} of {2})." -f $VMToolsName, $attempt, $MaxAttempts)
            continue
        }

        $installed = $true
        Write-Information "$VMToolsName installed successfully."

        if (Get-VMToolsService -MaxRetries $MaxRetries -RetryInterval $RetryInterval) {
            Write-Information "$VMToolsName service is running."
            exit 0
        }

        Write-Warning ("{0} service is not running after installation (attempt {1} of {2})." -f $VMToolsName, $attempt, $MaxAttempts)
    }

    if (-not $installed) {
        throw "Failed to install $VMToolsName."
    }
    throw "$VMToolsName service is not running."
} finally {
    if ($transcribing) {
        Stop-Transcript | Out-Null
    }
}
