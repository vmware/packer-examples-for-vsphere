# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# Runs ansible/roles/clean/files/windows-reset-network.ps1 with the network cmdlets mocked.

# Pester shares variables between blocks, and the stubs declare the parameters that the mocks filter on.
[Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseDeclaredVarsMoreThanAssignments", "")]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSReviewUnusedParameter", "")]
param ()

BeforeAll {
    $Script = Join-Path $PSScriptRoot "../../ansible/roles/clean/files/windows-reset-network.ps1"

    # The network cmdlets exist only on Windows, where they take CIM instances. Functions take precedence
    # over cmdlets, so these stubs let the mocks accept plain objects everywhere.
    $Stubs = @{
        "Get-NetIPAddress"           = { [CmdletBinding()] param ($AddressFamily, $IPAddress, $PolicyStore) }
        "Remove-NetIPAddress"        = { [CmdletBinding()] param ($InterfaceIndex, $AddressFamily, $IPAddress, $PolicyStore, [switch]$Confirm) }
        "Get-NetRoute"               = { [CmdletBinding()] param ($InterfaceIndex, $AddressFamily, $PolicyStore) }
        "Remove-NetRoute"            = {
            [CmdletBinding()]
            param ([Parameter(ValueFromPipeline)]$InputObject, [switch]$Confirm)
            process {}
        }
        "Get-NetAdapter"             = { [CmdletBinding()] param ($InterfaceIndex) }
        "Set-NetIPInterface"         = { [CmdletBinding()] param ($InterfaceIndex, $AddressFamily, $Dhcp, $PolicyStore) }
        "Set-DnsClientServerAddress" = { [CmdletBinding()] param ($InterfaceIndex, [switch]$ResetServerAddresses) }
    }
    foreach ($name in $Stubs.Keys) {
        New-Item "Function:\global:$name" -Value $Stubs[$name] | Out-Null
    }
}

AfterAll {
    foreach ($name in $Stubs.Keys) { Remove-Item "Function:\$name" }
}

Describe "windows-reset-network.ps1" {
    BeforeEach {
        Mock Get-NetIPAddress { [pscustomobject]@{ IPAddress = "172.16.100.192"; InterfaceIndex = 4 } }
        Mock Get-NetRoute { [pscustomobject]@{ DestinationPrefix = "0.0.0.0/0"; InterfaceIndex = 4 } }
        Mock Remove-NetRoute {}
        Mock Remove-NetIPAddress {}
        Mock Get-NetAdapter { [pscustomobject]@{ InterfaceGuid = "{11111111-2222-3333-4444-555555555555}" } }
        Mock Set-NetIPInterface {}
        Mock Set-ItemProperty {}
        Mock Set-DnsClientServerAddress {}
    }

    It "resets the persistent configuration to DHCP" {
        & $Script -IPAddress "172.16.100.192" | Out-Null
        Should -Invoke Get-NetIPAddress -Times 1 -Exactly -ParameterFilter { $IPAddress -eq "172.16.100.192" -and $PolicyStore -eq "PersistentStore" }
        Should -Invoke Get-NetRoute -Times 1 -Exactly -ParameterFilter { $InterfaceIndex -eq 4 -and $PolicyStore -eq "PersistentStore" }
        Should -Invoke Remove-NetRoute -Times 1 -Exactly
        Should -Invoke Remove-NetIPAddress -Times 1 -Exactly -ParameterFilter {
            $InterfaceIndex -eq 4 -and $IPAddress -eq "172.16.100.192" -and $PolicyStore -eq "PersistentStore"
        }
        Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
            $Path -eq "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\{11111111-2222-3333-4444-555555555555}" -and
            $Name -eq "EnableDHCP" -and $Value -eq 1
        }
        Should -Invoke Set-DnsClientServerAddress -Times 1 -Exactly -ParameterFilter { $InterfaceIndex -eq 4 -and $ResetServerAddresses }
    }

    It "changes only the persistent configuration" {
        & $Script -IPAddress "172.16.100.192" | Out-Null
        Should -Invoke Remove-NetIPAddress -Times 0 -Exactly -ParameterFilter { $PolicyStore -ne "PersistentStore" }
        # Set-NetIPInterface -Dhcp Enabled starts DHCP at once, even for the persistent store.
        Should -Invoke Set-NetIPInterface -Times 0 -Exactly
    }

    It "does nothing when the address isn't in the persistent configuration" {
        Mock Get-NetIPAddress {}
        $output = & $Script -IPAddress "172.16.100.192"
        $output | Should -Contain "The static IP address 172.16.100.192 is not in the persistent configuration."
        Should -Invoke Remove-NetIPAddress -Times 0 -Exactly
        Should -Invoke Set-ItemProperty -Times 0 -Exactly
        Should -Invoke Set-DnsClientServerAddress -Times 0 -Exactly
    }

    It "reports no change to Ansible when there's nothing to reset" {
        Mock Get-NetIPAddress {}
        $Ansible = [pscustomobject]@{ Changed = $true }
        & $Script -IPAddress "172.16.100.192" | Out-Null
        $Ansible.Changed | Should -BeFalse
    }
}
