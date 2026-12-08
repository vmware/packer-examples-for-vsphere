# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

<#
    .SYNOPSIS
    Resets a static IPv4 address to DHCP from the next restart.

    .DESCRIPTION
    The script changes only the persistent network configuration, which Windows applies when it starts.
    The running configuration keeps the static address, so Packer can still connect to shut the virtual
    machine down, and the template uses DHCP from its next start.

    DHCP is turned on in the registry rather than with Set-NetIPInterface, because Set-NetIPInterface
    -Dhcp Enabled starts DHCP at once, even with -PolicyStore PersistentStore, which drops the connection.

    The DNS servers are reset at once, because the connection uses the IP address.
#>

param (
    [Parameter(Mandatory = $true)]
    [string]$IPAddress
)

$ErrorActionPreference = 'Stop'

$address = Get-NetIPAddress -AddressFamily IPv4 -IPAddress $IPAddress -PolicyStore PersistentStore -ErrorAction SilentlyContinue |
    Select-Object -First 1
if (-not $address) {
    Write-Output "The static IP address $IPAddress is not in the persistent configuration."
    if ($Ansible) { $Ansible.Changed = $false }
    return
}

$index = $address.InterfaceIndex
Write-Output "Resetting the static IP address $IPAddress on interface $index to DHCP from the next restart..."
Get-NetRoute -InterfaceIndex $index -AddressFamily IPv4 -PolicyStore PersistentStore -ErrorAction SilentlyContinue |
    Remove-NetRoute -Confirm:$false
Remove-NetIPAddress -InterfaceIndex $index -AddressFamily IPv4 -IPAddress $IPAddress -PolicyStore PersistentStore -Confirm:$false
$adapter = Get-NetAdapter -InterfaceIndex $index
$key = "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$($adapter.InterfaceGuid)"
# EnableDHCP already exists as a DWORD value, which is 0 while the address is static.
Set-ItemProperty -Path $key -Name EnableDHCP -Value 1
Set-DnsClientServerAddress -InterfaceIndex $index -ResetServerAddresses
