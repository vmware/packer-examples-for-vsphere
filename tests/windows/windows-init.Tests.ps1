# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# Runs scripts/windows/windows-init.ps1 with the network, WinRM, firewall, and registry changes mocked.

# Pester shares variables between blocks, and the stubs declare the parameters that the mocks filter on.
[Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseDeclaredVarsMoreThanAssignments", "")]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSReviewUnusedParameter", "")]
param ()

BeforeAll {
    $Script = Join-Path $PSScriptRoot "../../scripts/windows/windows-init.ps1"

    # The network and firewall cmdlets exist only on Windows, where they take CIM instances. Functions take
    # precedence over cmdlets and over winrm.cmd, so these stubs let the mocks accept plain objects
    # everywhere.
    $Stubs = @{
        "Get-NetConnectionProfile" = { [CmdletBinding()] param () }
        "Set-NetConnectionProfile" = {
            [CmdletBinding()]
            param ([Parameter(ValueFromPipeline)]$InputObject, $NetworkCategory)
            process {}
        }
        "Get-NetFirewallRule"      = { [CmdletBinding()] param ($Name) }
        "Enable-NetFirewallRule"   = {
            [CmdletBinding()]
            param ([Parameter(ValueFromPipeline)]$InputObject)
            process {}
        }
        "winrm"                    = { param ([Parameter(ValueFromRemainingArguments)]$Arguments) }
        "Get-NetAdapter"           = { [CmdletBinding()] param ([switch]$Physical) }
        "Set-NetIPInterface"       = { [CmdletBinding()] param ($InterfaceIndex, $AddressFamily, $Dhcp) }
        "Get-NetIPAddress"         = { [CmdletBinding()] param ($InterfaceIndex, $AddressFamily) }
        "Remove-NetIPAddress"      = {
            [CmdletBinding()]
            param ([Parameter(ValueFromPipeline)]$InputObject, [switch]$Confirm)
            process {}
        }
        "Get-NetRoute"             = { [CmdletBinding()] param ($InterfaceIndex, $AddressFamily, $DestinationPrefix) }
        "Remove-NetRoute"          = {
            [CmdletBinding()]
            param ([Parameter(ValueFromPipeline)]$InputObject, [switch]$Confirm)
            process {}
        }
        "New-NetIPAddress"         = { [CmdletBinding()] param ($InterfaceIndex, $AddressFamily, $IPAddress, $PrefixLength, $DefaultGateway) }
        "Set-DnsClientServerAddress" = { [CmdletBinding()] param ($InterfaceIndex, $ServerAddresses) }
    }
    foreach ($name in $Stubs.Keys) {
        New-Item "Function:\global:$name" -Value $Stubs[$name] | Out-Null
    }

    $Queue = [System.Collections.Queue]::new()
    # The order of the calls, and the network adapters to return in turn, for the static IP address tests.
    $Calls = [System.Collections.Generic.List[string]]::new()
    $Adapters = [System.Collections.Queue]::new()

    # Makes Get-NetConnectionProfile return each set of profile names in turn, where an empty set means
    # that there's no connection profile yet.
    function Use-ConnectionProfile {
        param ([object[]]$Name)
        $Queue.Clear()
        foreach ($n in $Name) { $Queue.Enqueue($n) }
        Mock Get-NetConnectionProfile {
            # The last set repeats.
            $names = if ($Queue.Count -gt 1) { $Queue.Dequeue() } else { $Queue.Peek() }
            foreach ($name in $names) { [pscustomobject]@{ Name = $name } }
        }
    }

    function Invoke-Script {
        param ([hashtable]$Parameters = @{})
        # Collect the warnings with the output.
        & $Script @Parameters 3>&1 | ForEach-Object { "$_" }
    }
}

AfterAll {
    foreach ($name in $Stubs.Keys) { Remove-Item "Function:\$name" }
}

Describe "windows-init.ps1" {
    BeforeEach {
        Mock Start-Sleep {}
        Mock Start-Transcript {}
        Mock Stop-Transcript {}
        Mock Set-NetConnectionProfile {}
        Mock Get-NetFirewallRule { [pscustomobject]@{ Name = "WINRM-HTTP-In-TCP" } }
        Mock Enable-NetFirewallRule {}
        Mock winrm {}
        Mock Set-ItemProperty {}
        Use-ConnectionProfile @(, "Network")
    }

    Context "network connection profiles" {
        It "sets the profile to Private without waiting when the network is identified" {
            Invoke-Script | Out-Null
            Should -Invoke Start-Sleep -Times 0 -Exactly
            Should -Invoke Set-NetConnectionProfile -Times 1 -Exactly -ParameterFilter {
                $InputObject.Name -eq "Network" -and $NetworkCategory -eq "Private"
            }
        }

        It "waits while the network is identified" {
            Use-ConnectionProfile "Identifying...", "Identifying...", "Network"
            Invoke-Script | Out-Null
            Should -Invoke Start-Sleep -Times 2 -Exactly -ParameterFilter { $Seconds -eq 10 }
            Should -Invoke Set-NetConnectionProfile -Times 1 -Exactly -ParameterFilter { $InputObject.Name -eq "Network" }
        }

        It "waits while there's no connection profile" {
            Use-ConnectionProfile @(), "Network"
            Invoke-Script | Out-Null
            Should -Invoke Start-Sleep -Times 1 -Exactly
            Should -Invoke Set-NetConnectionProfile -Times 1 -Exactly -ParameterFilter { $InputObject.Name -eq "Network" }
        }

        It "waits while any of several networks is identified, then sets each one" {
            Use-ConnectionProfile @("Network 1", "Identifying..."), @("Network 1", "Network 2")
            Invoke-Script | Out-Null
            Should -Invoke Start-Sleep -Times 1 -Exactly
            Should -Invoke Set-NetConnectionProfile -Times 1 -Exactly -ParameterFilter { $InputObject.Name -eq "Network 1" }
            Should -Invoke Set-NetConnectionProfile -Times 1 -Exactly -ParameterFilter { $InputObject.Name -eq "Network 2" }
        }

        It "continues after the timeout when the network isn't identified" {
            Use-ConnectionProfile @(, "Identifying...")
            $output = Invoke-Script @{ NetworkTimeout = 0 }
            $output | Should -Contain "The network was not identified within 0 seconds."
            Should -Invoke Start-Sleep -Times 0 -Exactly
            Should -Invoke winrm -Times 3 -Exactly
        }
    }

    Context "Windows Remote Management" {
        It "enables WinRM with Basic authentication over HTTP" {
            Invoke-Script | Out-Null
            Should -Invoke winrm -Times 3 -Exactly
            Should -Invoke winrm -Times 1 -Exactly -ParameterFilter { "$Arguments" -eq "quickconfig -quiet" }
            Should -Invoke winrm -Times 1 -Exactly -ParameterFilter { "$Arguments" -eq 'set winrm/config/service @{AllowUnencrypted="true"}' }
            Should -Invoke winrm -Times 1 -Exactly -ParameterFilter { "$Arguments" -eq 'set winrm/config/service/auth @{Basic="true"}' }
        }

        It "enables the WinRM HTTP firewall rules by name" {
            Mock Get-NetFirewallRule {
                [pscustomobject]@{ Name = "WINRM-HTTP-In-TCP" }
                [pscustomobject]@{ Name = "WINRM-HTTP-In-TCP-PUBLIC" }
            }
            Invoke-Script | Out-Null
            Should -Invoke Get-NetFirewallRule -Times 1 -Exactly -ParameterFilter { $Name -eq "WINRM-HTTP-In-TCP*" }
            Should -Invoke Enable-NetFirewallRule -Times 1 -Exactly -ParameterFilter { $InputObject.Name -eq "WINRM-HTTP-In-TCP" }
            Should -Invoke Enable-NetFirewallRule -Times 1 -Exactly -ParameterFilter { $InputObject.Name -eq "WINRM-HTTP-In-TCP-PUBLIC" }
        }

        It "warns when there are no WinRM HTTP firewall rules" {
            Mock Get-NetFirewallRule {}
            $output = Invoke-Script
            $output | Should -Contain "No Windows Remote Management (HTTP-In) firewall rules were found."
            Should -Invoke Enable-NetFirewallRule -Times 0 -Exactly
        }
    }

    It "writes a transcript and stops it" {
        Invoke-Script | Out-Null
        Should -Invoke Start-Transcript -Times 1 -Exactly -ParameterFilter {
            $Path -eq "$env:SystemRoot\Temp\packer-windows-init.log" -and $Append
        }
        Should -Invoke Stop-Transcript -Times 1 -Exactly
    }

    It "continues without a transcript when it can't start" {
        Mock Start-Transcript { throw "Access denied." }
        $output = Invoke-Script
        $output | Should -Contain "Failed to start the transcript: Access denied."
        Should -Invoke winrm -Times 3 -Exactly
        Should -Invoke Stop-Transcript -Times 0 -Exactly
    }

    Context "static IP address" {
        BeforeEach {
            Mock Get-NetAdapter { [pscustomobject]@{ Name = "Ethernet0"; ifIndex = 4; Status = "Up" } }
            Mock Set-NetIPInterface {}
            Mock Get-NetIPAddress { [pscustomobject]@{ IPAddress = "169.254.212.44" } }
            Mock Remove-NetIPAddress {}
            Mock Get-NetRoute { [pscustomobject]@{ DestinationPrefix = "0.0.0.0/0" } }
            Mock Remove-NetRoute {}
            Mock New-NetIPAddress {}
            Mock Set-DnsClientServerAddress {}
            $Static = @{ IPAddress = "172.16.100.192"; PrefixLength = 24; Gateway = "172.16.100.1"; DnsServers = "172.16.11.4, 172.16.11.5" }
        }

        It "doesn't change the IP address by default" {
            Invoke-Script | Out-Null
            Should -Invoke Get-NetAdapter -Times 0 -Exactly
            Should -Invoke New-NetIPAddress -Times 0 -Exactly
        }

        It "replaces the automatic address with the static IP address" {
            Invoke-Script $Static | Out-Null
            Should -Invoke Set-NetIPInterface -Times 1 -Exactly -ParameterFilter { $InterfaceIndex -eq 4 -and $AddressFamily -eq "IPv4" -and $Dhcp -eq "Disabled" }
            Should -Invoke Remove-NetIPAddress -Times 1 -Exactly -ParameterFilter { $InputObject.IPAddress -eq "169.254.212.44" }
            Should -Invoke Remove-NetRoute -Times 1 -Exactly
            Should -Invoke New-NetIPAddress -Times 1 -Exactly -ParameterFilter {
                $InterfaceIndex -eq 4 -and $IPAddress -eq "172.16.100.192" -and $PrefixLength -eq 24 -and $DefaultGateway -eq "172.16.100.1"
            }
            Should -Invoke Set-DnsClientServerAddress -Times 1 -Exactly -ParameterFilter {
                $InterfaceIndex -eq 4 -and ($ServerAddresses -join ";") -eq "172.16.11.4;172.16.11.5"
            }
        }

        It "sets the static IP address before it waits for the network" {
            $Calls.Clear()
            Mock New-NetIPAddress { $Calls.Add("address") }
            Mock Get-NetConnectionProfile { $Calls.Add("profile"); [pscustomobject]@{ Name = "Network" } }
            Invoke-Script $Static | Out-Null
            $Calls[0] | Should -Be "address"
            $Calls | Should -Contain "profile"
        }

        It "skips the DNS servers when there are none" {
            $Static.Remove("DnsServers")
            Invoke-Script $Static | Out-Null
            Should -Invoke New-NetIPAddress -Times 1 -Exactly
            Should -Invoke Set-DnsClientServerAddress -Times 0 -Exactly
        }

        It "waits for the network adapter to be connected" {
            $Adapters.Clear()
            foreach ($name in "", "", "Ethernet0") { $Adapters.Enqueue($name) }
            Mock Get-NetAdapter {
                $name = $Adapters.Dequeue()
                if ($name) { [pscustomobject]@{ Name = $name; ifIndex = 4; Status = "Up" } }
            }
            Invoke-Script $Static | Out-Null
            Should -Invoke Get-NetAdapter -Times 3 -Exactly
            Should -Invoke New-NetIPAddress -Times 1 -Exactly
        }

        It "uses only a connected physical adapter" {
            Mock Get-NetAdapter {
                [pscustomobject]@{ Name = "Ethernet1"; ifIndex = 7; Status = "Disconnected" }
                [pscustomobject]@{ Name = "Ethernet0"; ifIndex = 4; Status = "Up" }
            }
            Invoke-Script $Static | Out-Null
            Should -Invoke Get-NetAdapter -Times 1 -Exactly -ParameterFilter { $Physical }
            Should -Invoke New-NetIPAddress -Times 1 -Exactly -ParameterFilter { $InterfaceIndex -eq 4 }
        }

        It "fails when no adapter is connected before the timeout" {
            Mock Get-NetAdapter {}
            { Invoke-Script ($Static + @{ NetworkTimeout = 0 }) } | Should -Throw "No connected network adapter was found within 0 seconds."
            Should -Invoke winrm -Times 0 -Exactly
            Should -Invoke Stop-Transcript -Times 1 -Exactly
        }

        It "fails when -IPAddress is set without -PrefixLength or -Gateway" {
            { Invoke-Script @{ IPAddress = "172.16.100.192" } } | Should -Throw "-IPAddress needs -PrefixLength and -Gateway."
            Should -Invoke New-NetIPAddress -Times 0 -Exactly
        }
    }

    It "resets the autologon count" {
        Invoke-Script | Out-Null
        Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
            $Path -eq 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' -and $Name -eq "AutoLogonCount" -and $Value -eq 0
        }
    }
}
