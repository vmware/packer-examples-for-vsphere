# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# Generalizes Windows with Sysprep and shuts it down. The shutdown command starts it as a scheduled task
# when vm_sysprep is true, so that it keeps running when Sysprep removes the network adapter.

$ErrorActionPreference = 'Stop'
Remove-Item -LiteralPath $PSCommandPath -Force
Unregister-ScheduledTask -TaskName 'packer-sysprep' -Confirm:$false

$sysprepPath = Join-Path $env:SystemRoot 'System32\Sysprep'
$answerFile = Join-Path $sysprepPath 'unattend.xml'
$logFile = Join-Path $sysprepPath 'Panther\setupact.log'
$component = 'processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS"'
$inputLocale = (Get-WinUserLanguageList)[0].InputMethodTips[0]

@"
<?xml version="1.0" encoding="utf-8"?>
<unattend xmlns="urn:schemas-microsoft-com:unattend">
  <settings pass="specialize">
    <component name="Microsoft-Windows-Shell-Setup" $component>
      <ComputerName>*</ComputerName>
      <TimeZone>$((Get-TimeZone).Id)</TimeZone>
    </component>
  </settings>
  <settings pass="oobeSystem">
    <component name="Microsoft-Windows-International-Core" $component>
      <InputLocale>$inputLocale</InputLocale>
      <SystemLocale>$((Get-WinSystemLocale).Name)</SystemLocale>
      <UILanguage>$([System.Globalization.CultureInfo]::InstalledUICulture.Name)</UILanguage>
      <UserLocale>$((Get-Culture).Name)</UserLocale>
    </component>
    <component name="Microsoft-Windows-Shell-Setup" $component>
      <OOBE>
        <HideEULAPage>true</HideEULAPage>
        <HideOnlineAccountScreens>true</HideOnlineAccountScreens>
        <HideWirelessSetupInOOBE>true</HideWirelessSetupInOOBE>
        <ProtectYourPC>3</ProtectYourPC>
      </OOBE>
    </component>
  </settings>
</unattend>
"@ | Set-Content -LiteralPath $answerFile -Encoding UTF8

# Turns off BitLocker, which stops Sysprep. Windows 11 turns on device encryption when the virtual
# machine has a virtual TPM.
if (Get-Command -Name 'Get-BitLockerVolume' -ErrorAction SilentlyContinue) {
    $volume = Get-BitLockerVolume -MountPoint $env:SystemDrive
    if ($volume.VolumeStatus -ne 'FullyDecrypted') {
        Write-Output "Turning off BitLocker on $env:SystemDrive."
        Disable-BitLocker -MountPoint $env:SystemDrive | Out-Null
        while ((Get-BitLockerVolume -MountPoint $env:SystemDrive).VolumeStatus -ne 'FullyDecrypted') {
            Start-Sleep -Seconds 10
        }
    }
}

# Removes the Store apps that stop Sysprep, then tries again.
for ($try = 1; $try -le 3; $try++) {
    Remove-Item -LiteralPath (Split-Path $logFile) -Recurse -Force -ErrorAction SilentlyContinue
    Start-Process -FilePath (Join-Path $sysprepPath 'sysprep.exe') -Wait -ArgumentList @(
        '/generalize', '/oobe', '/quit', '/quiet', "/unattend:$answerFile"
    )
    $state = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Setup\State').ImageState
    if ($state -eq 'IMAGE_STATE_GENERALIZE_RESEAL_TO_OOBE') {
        Write-Output 'Sysprep generalized Windows.'
        & shutdown.exe /s /t 10 /f /d p:4:1 /c "Shutdown by Packer"
        exit 0
    }
    $packages = Select-String -LiteralPath $logFile -Pattern 'SYSPRP Package (\S+) was installed for a user' |
        ForEach-Object { $_.Matches[0].Groups[1].Value } | Sort-Object -Unique
    if (-not $packages) {
        break
    }
    foreach ($package in $packages) {
        Write-Output "Removing the Store app that stops Sysprep: $package"
        Remove-AppxPackage -Package $package -AllUsers
    }
}

Get-Content -LiteralPath $logFile -Tail 30 -ErrorAction SilentlyContinue
throw 'Sysprep did not generalize Windows. See the log above.'
