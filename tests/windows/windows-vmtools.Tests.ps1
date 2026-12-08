# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# Runs scripts/windows/windows-vmtools.ps1 with the registry, the service, and the installers mocked.

# Pester shares variables between blocks, and the stubs declare the parameters that the mocks filter on.
[Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseDeclaredVarsMoreThanAssignments", "")]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSReviewUnusedParameter", "")]
param ()

BeforeAll {
    $Script = Join-Path $PSScriptRoot "../../scripts/windows/windows-vmtools.ps1"
    # Get-Service exists only on Windows, and a command must exist to be mocked.
    if (-not (Get-Command Get-Service -ErrorAction SilentlyContinue)) {
        function global:Get-Service { param ($Name) }
        $StubbedGetService = $true
    }

    # Returns an uninstall registry key for each product code.
    function Get-UninstallKey {
        param ([string[]]$ProductCode, [string]$DisplayName = "VMware Tools")
        foreach ($code in $ProductCode) {
            $key = [pscustomobject]@{ PSChildName = $code; DisplayName = $DisplayName }
            $key | Add-Member ScriptMethod GetValue { param ($Name) $this.$Name }
            $key
        }
    }

    $Queue = [System.Collections.Queue]::new()

    # Makes Get-Service return each status in turn, where $null means the service does not exist yet.
    function Use-ServiceStatus {
        param ([AllowNull()][string[]]$Status)
        $Queue.Clear()
        foreach ($s in $Status) { $Queue.Enqueue($s) }
        Mock Get-Service {
            # The last status repeats.
            $status = if ($Queue.Count -gt 1) { $Queue.Dequeue() } else { $Queue.Peek() }
            if (-not $status) { throw "Cannot find any service with service name 'VMTools'." }
            [pscustomobject]@{ Status = $status }
        }
    }

    function Invoke-Script {
        param ([hashtable]$Parameters = @{})
        # Collect the warnings and the information messages with the output.
        & $Script @Parameters -MaxRetries 3 -RetryInterval 0 3>&1 6>&1 | ForEach-Object { "$_" }
    }
}

AfterAll {
    if ($StubbedGetService) { Remove-Item Function:\Get-Service }
}

Describe "windows-vmtools.ps1" {
    BeforeEach {
        Mock Start-Sleep {}
        Mock Start-Transcript {}
        Mock Stop-Transcript {}
        Mock Get-ChildItem {}
        Mock Get-PSDrive {
            foreach ($letter in "C", "D", "E") {
                [pscustomobject]@{ Root = "${letter}:\" }
            }
        }
        Mock Test-Path { $Path -eq "E:\Program Files\VMware\VMware Tools" -or $Path -eq "E:\setup64.exe" }
        Mock Start-Process { [pscustomobject]@{ ExitCode = 0 } }
        Use-ServiceStatus Running
    }

    Context "when VMware Tools is installed" {
        BeforeEach {
            Mock Get-ChildItem { Get-UninstallKey "{TOOLS}" } -ParameterFilter { $Path -notlike "*Wow6432Node*" }
        }

        It "exits when the service is running" {
            $output = Invoke-Script
            $LASTEXITCODE | Should -Be 0
            $output | Should -Contain "VMware Tools is already installed and running."
            Should -Invoke Start-Process -Times 0 -Exactly
        }

        It "retries while the service does not exist and is not running" {
            Use-ServiceStatus $null, Stopped, Running
            Invoke-Script | Should -Contain "VMware Tools is already installed and running."
            Should -Invoke Get-Service -Times 3 -Exactly
            Should -Invoke Start-Process -Times 0 -Exactly
        }

        It "reinstalls when the service does not run" {
            Use-ServiceStatus Stopped, Stopped, Stopped, Running
            $output = Invoke-Script
            $output | Should -Contain "VMware Tools service is not running. Uninstalling and reinstalling..."
            $output | Should -Contain "VMware Tools service is running."
            Should -Invoke Start-Process -Times 1 -Exactly -ParameterFilter { $FilePath -eq "msiexec.exe" -and $ArgumentList -eq "/X {TOOLS} /quiet /norestart" }
            Should -Invoke Start-Process -Times 1 -Exactly -ParameterFilter { $FilePath -eq "E:\setup64.exe" }
        }

        It "uninstalls each product code once" {
            Mock Get-ChildItem { Get-UninstallKey "{TOOLS}", "{OTHER}" } -ParameterFilter { $Path -like "*Wow6432Node*" }
            Use-ServiceStatus Stopped, Stopped, Stopped, Running
            Invoke-Script
            Should -Invoke Start-Process -Times 2 -Exactly -ParameterFilter { $FilePath -eq "msiexec.exe" }
            Should -Invoke Start-Process -Times 1 -Exactly -ParameterFilter { $ArgumentList -eq "/X {TOOLS} /quiet /norestart" }
            Should -Invoke Start-Process -Times 1 -Exactly -ParameterFilter { $ArgumentList -eq "/X {OTHER} /quiet /norestart" }
        }

        It "fails when the uninstall fails" {
            Use-ServiceStatus Stopped
            Mock Start-Process { [pscustomobject]@{ ExitCode = 1603 } } -ParameterFilter { $FilePath -eq "msiexec.exe" }
            { Invoke-Script } | Should -Throw "Failed to uninstall VMware Tools {TOOLS}: msiexec exited with code 1603."
            Should -Invoke Start-Process -Times 0 -Exactly -ParameterFilter { $FilePath -eq "E:\setup64.exe" }
        }
    }

    Context "when VMware Tools is not installed" {
        It "installs and waits for the service to be created" {
            Use-ServiceStatus $null, $null, Running
            $output = Invoke-Script
            $output | Should -Contain "VMware Tools is not installed. Proceeding with installation..."
            $output | Should -Contain "VMware Tools service is running."
            Should -Invoke Get-Service -Times 3 -Exactly
            Should -Invoke Start-Process -Times 1 -Exactly -ParameterFilter { $FilePath -eq "E:\setup64.exe" -and $ArgumentList -eq '/s /v "/qb REBOOT=R"' }
        }

        It "prefers setup.exe over setup64.exe" {
            Mock Test-Path {
                $Path -eq "E:\Program Files\VMware\VMware Tools" -or $Path -eq "E:\setup.exe" -or $Path -eq "E:\setup64.exe"
            }
            Invoke-Script
            Should -Invoke Start-Process -Times 1 -Exactly -ParameterFilter { $FilePath -eq "E:\setup.exe" }
        }

        It "installs when a registry path cannot be read" {
            Mock Get-ChildItem { throw "Access denied." }
            $output = Invoke-Script
            $output | Should -Contain "Failed to access registry path: HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall. Access denied."
            Should -Invoke Start-Process -Times 1 -Exactly -ParameterFilter { $FilePath -eq "E:\setup64.exe" }
        }

        It "accepts exit code 3010, which requires a restart" {
            Mock Start-Process { [pscustomobject]@{ ExitCode = 3010 } }
            Invoke-Script | Should -Contain "VMware Tools installed successfully."
        }

        It "fails when setup exits with an error" {
            Mock Start-Process { [pscustomobject]@{ ExitCode = 1603 } }
            { Invoke-Script } | Should -Throw "Failed to install VMware Tools."
            Should -Invoke Get-Service -Times 0 -Exactly
        }

        It "fails when there is no setup file" {
            Mock Test-Path { $false }
            { Invoke-Script } | Should -Throw "VMware Tools setup was not found on any drive."
            Should -Invoke Start-Process -Times 0 -Exactly
            Should -Invoke Stop-Transcript -Times 1 -Exactly
        }

        It "installs again when the service is not running after the first install" {
            Use-ServiceStatus $null, $null, $null, Running
            $output = Invoke-Script
            $output | Should -Contain "VMware Tools service is running."
            Should -Invoke Start-Process -Times 2 -Exactly -ParameterFilter { $FilePath -eq "E:\setup64.exe" }
            Should -Invoke Get-Service -Times 4 -Exactly
        }

        It "fails when the service does not run after the install" {
            Use-ServiceStatus $null
            { Invoke-Script } | Should -Throw "VMware Tools service is not running."
            Should -Invoke Start-Process -Times 3 -Exactly -ParameterFilter { $FilePath -eq "E:\setup64.exe" }
            Should -Invoke Get-Service -Times 9 -Exactly
        }
    }

    Context "setup discovery" {
        It "uses the drive that contains the setup file" {
            Mock Test-Path { $Path -eq "D:\Program Files\VMware\VMware Tools" -or $Path -eq "D:\setup64.exe" }
            Invoke-Script | Out-Null
            Should -Invoke Get-PSDrive -Times 1 -Exactly
            Should -Invoke Start-Process -Times 1 -Exactly -ParameterFilter { $FilePath -eq "D:\setup64.exe" }
        }

        It "ignores a setup file that is not on the VMware Tools media" {
            Mock Test-Path {
                $Path -eq "D:\setup.exe" -or $Path -eq "E:\Program Files\VMware\VMware Tools" -or $Path -eq "E:\setup64.exe"
            }
            Invoke-Script | Out-Null
            Should -Invoke Start-Process -Times 1 -Exactly -ParameterFilter { $FilePath -eq "E:\setup64.exe" }
        }

        It "prefers setup.exe on another drive over setup64.exe" {
            Mock Test-Path {
                $Path -eq "D:\Program Files\VMware\VMware Tools" -or $Path -eq "D:\setup64.exe" -or
                $Path -eq "E:\Program Files\VMware\VMware Tools" -or $Path -eq "E:\setup.exe"
            }
            Invoke-Script | Out-Null
            Should -Invoke Start-Process -Times 1 -Exactly -ParameterFilter { $FilePath -eq "E:\setup.exe" }
        }

        It "uses an explicit setup path without searching the other drives" {
            Mock Test-Path { $Path -eq "Z:\Program Files\VMware\VMware Tools" -or $Path -eq "Z:\setup.exe" }
            Invoke-Script @{ SetupPath = "Z:" } | Out-Null
            Should -Invoke Get-PSDrive -Times 0 -Exactly
            Should -Invoke Start-Process -Times 1 -Exactly -ParameterFilter { $FilePath -eq "Z:\setup.exe" }
        }
    }

    Context "transcript" {
        It "starts the transcript and stops it" {
            Invoke-Script | Out-Null
            Should -Invoke Start-Transcript -Times 1 -Exactly -ParameterFilter {
                $Path -eq "$env:SystemRoot\Temp\packer-windows-vmtools.log" -and $Append
            }
            Should -Invoke Stop-Transcript -Times 1 -Exactly
        }

        It "continues without a transcript when it can't start" {
            Mock Start-Transcript { throw "Access denied." }
            $output = Invoke-Script
            $output | Should -Contain "Failed to start the transcript: Access denied."
            $output | Should -Contain "VMware Tools service is running."
            Should -Invoke Stop-Transcript -Times 0 -Exactly
        }
    }
}
