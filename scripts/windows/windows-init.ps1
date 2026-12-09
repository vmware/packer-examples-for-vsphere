# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

<#
    .DESCRIPTION
    Enables Windows Remote Management on Windows builds.

    With -IPAddress, -PrefixLength, and -Gateway, the script first sets a static IPv4 address on the
    network adapter, instead of the address from DHCP. -DnsServers takes a comma-separated list. The
    Ansible clean role resets the address to DHCP at the end of the build.

    The script writes a transcript to C:\Windows\Temp\packer-windows-init.log, which the Ansible clean
    role removes at the end of the build.
#>

param (
    [int]$NetworkTimeout = 300,
    [int]$NetworkRetryInterval = 10,
    [string]$IPAddress = "",
    [int]$PrefixLength = 0,
    [string]$Gateway = "",
    [string]$DnsServers = ""
)

$ErrorActionPreference = 'Stop'

# Sets a static IPv4 address on the first connected physical network adapter. The adapter appears once
# VMware Tools has installed its driver, so the function waits for it.
Function Set-StaticIPAddress {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param (
        [string]$IPAddress,
        [int]$PrefixLength,
        [string]$Gateway,
        [string[]]$DnsServers,
        [int]$Timeout,
        [int]$RetryInterval
    )

    $stopwatch = [Diagnostics.Stopwatch]::StartNew()
    while ($true) {
        $adapter = Get-NetAdapter -Physical -ErrorAction SilentlyContinue |
            Where-Object Status -EQ 'Up' |
            Sort-Object -Property ifIndex |
            Select-Object -First 1
        if ($adapter) {
            break
        }
        if ($stopwatch.Elapsed.TotalSeconds -ge $Timeout) {
            throw "No connected network adapter was found within $Timeout seconds."
        }
        Start-Sleep -Seconds $RetryInterval
    }

    if (-not $PSCmdlet.ShouldProcess($adapter.Name, "Set the static IP address $IPAddress/$PrefixLength")) {
        return
    }

    Write-Output ("Setting the static IP address {0}/{1} on {2}..." -f $IPAddress, $PrefixLength, $adapter.Name)
    # Remove the addresses and the default route from DHCP or automatic private addressing first.
    Set-NetIPInterface -InterfaceIndex $adapter.ifIndex -AddressFamily IPv4 -Dhcp Disabled
    Get-NetIPAddress -InterfaceIndex $adapter.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Remove-NetIPAddress -Confirm:$false
    Get-NetRoute -InterfaceIndex $adapter.ifIndex -AddressFamily IPv4 -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue |
        Remove-NetRoute -Confirm:$false
    New-NetIPAddress -InterfaceIndex $adapter.ifIndex -AddressFamily IPv4 -IPAddress $IPAddress -PrefixLength $PrefixLength -DefaultGateway $Gateway |
        Out-Null
    if ($DnsServers) {
        Set-DnsClientServerAddress -InterfaceIndex $adapter.ifIndex -ServerAddresses $DnsServers
    }
}

# The transcript helps to diagnose a failed first logon command. A failure to start it doesn't stop the script.
try {
    Start-Transcript -Path "$env:SystemRoot\Temp\packer-windows-init.log" -Append | Out-Null
    $transcribing = $true
} catch {
    Write-Warning ("Failed to start the transcript: {0}" -f $_)
    $transcribing = $false
}

try {
    if ($IPAddress) {
        if (-not $PrefixLength -or -not $Gateway) {
            throw "-IPAddress needs -PrefixLength and -Gateway."
        }
        $servers = @($DnsServers -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        Set-StaticIPAddress -IPAddress $IPAddress -PrefixLength $PrefixLength -Gateway $Gateway -DnsServers $servers `
            -Timeout $NetworkTimeout -RetryInterval $NetworkRetryInterval
    }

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
