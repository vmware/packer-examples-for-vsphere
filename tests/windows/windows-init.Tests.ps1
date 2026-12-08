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
    }
    foreach ($name in $Stubs.Keys) {
        New-Item "Function:\global:$name" -Value $Stubs[$name] | Out-Null
    }

    $Queue = [System.Collections.Queue]::new()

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

    It "resets the autologon count" {
        Invoke-Script | Out-Null
        Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
            $Path -eq 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' -and $Name -eq "AutoLogonCount" -and $Value -eq 0
        }
    }
}
