# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

<#
    .DESCRIPTION
    Enables Windows Remote Management on Windows builds.

    The script writes a transcript to C:\Windows\Temp\packer-windows-init.log, which the Ansible clean
    role removes at the end of the build.
#>

param (
    [int]$NetworkTimeout = 300,
    [int]$NetworkRetryInterval = 10
)

$ErrorActionPreference = 'Stop'

# The transcript helps to diagnose a failed first logon command. A failure to start it doesn't stop the script.
try {
    Start-Transcript -Path "$env:SystemRoot\Temp\packer-windows-init.log" -Append | Out-Null
    $transcribing = $true
} catch {
    Write-Warning ("Failed to start the transcript: {0}" -f $_)
    $transcribing = $false
}

try {
    # Wait until the network is identified, then set every connection profile to Private.
    # Continue after the timeout, so that Windows Remote Management is still configured.
    Write-Output 'Setting the network connection profiles to Private...'
    $stopwatch = [Diagnostics.Stopwatch]::StartNew()
    while ($true) {
        $connectionProfiles = @(Get-NetConnectionProfile -ErrorAction SilentlyContinue)
        if ($connectionProfiles.Count -gt 0 -and $connectionProfiles.Name -notcontains 'Identifying...') {
            break
        }
        if ($stopwatch.Elapsed.TotalSeconds -ge $NetworkTimeout) {
            Write-Warning "The network was not identified within $NetworkTimeout seconds."
            break
        }
        Start-Sleep -Seconds $NetworkRetryInterval
    }
    $connectionProfiles | Set-NetConnectionProfile -NetworkCategory Private

    # Set the Windows Remote Management configuration.
    Write-Output 'Setting the Windows Remote Management configuration...'
    winrm quickconfig -quiet
    winrm set winrm/config/service '@{AllowUnencrypted="true"}'
    winrm set winrm/config/service/auth '@{Basic="true"}'

    # Allow Windows Remote Management in the Windows Firewall.
    # Select the HTTP-In rules by name, because the display names are translated with the display language.
    Write-Output 'Allowing Windows Remote Management in the Windows Firewall...'
    $firewallRules = Get-NetFirewallRule -Name 'WINRM-HTTP-In-TCP*'
    if ($firewallRules) {
        $firewallRules | Enable-NetFirewallRule
    } else {
        Write-Warning 'No Windows Remote Management (HTTP-In) firewall rules were found.'
    }

    # Reset the autologon count.
    # Reference: https://docs.microsoft.com/en-us/windows-hardware/customize/desktop/unattend/microsoft-windows-shell-setup-autologon-logoncount#logoncount-known-issue
    Set-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' -Name AutoLogonCount -Value 0
} finally {
    if ($transcribing) {
        Stop-Transcript | Out-Null
    }
}
