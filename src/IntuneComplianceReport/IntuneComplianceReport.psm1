#requires -Version 5.1
Set-StrictMode -Version Latest

$script:IntuneComplianceReportGraphBaseUri = 'https://graph.microsoft.com/v1.0'
$script:IntuneComplianceReportGraphRetryCount = 0

$script:IntuneComplianceReportImportModuleCommand = {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Name
    )

    Import-Module -Name $Name -ErrorAction Stop
}

$script:IntuneComplianceReportConnectMgGraphCommand = {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNull()]
        [hashtable]$Parameter
    )

    Connect-MgGraph @Parameter -ErrorAction Stop
}

$script:IntuneComplianceReportGetMgEnvironmentCommand = {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Name
    )

    Get-MgEnvironment -Name $Name -ErrorAction Stop
}

$script:IntuneComplianceReportInvokeMgGraphRequestCommand = {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNull()]
        [hashtable]$Parameter
    )

    Invoke-MgGraphRequest @Parameter -ErrorAction Stop
}

$script:IntuneComplianceReportSleepCommand = {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateRange(0, 3600)]
        [int]$Seconds
    )

    if ($Seconds -gt 0) {
        Start-Sleep -Seconds $Seconds
    }
}

$script:IntuneComplianceReportJitterCommand = {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateRange(0, 300)]
        [int]$MaximumSeconds
    )

    if ($MaximumSeconds -le 0) {
        return 0
    }

    return (Get-Random -Minimum 0 -Maximum ($MaximumSeconds + 1))
}

$strModuleRoot = $PSScriptRoot
$arrPrivateScript = @(
    'Get-PowerShellModuleUsingHashtable.ps1',
    'Test-PowerShellModuleInstalledUsingHashtable.ps1',
    'Test-PowerShellModuleUpdatesAvailableUsingHashtable.ps1',
    'IntuneComplianceReport.Internal.ps1'
)

foreach ($strPrivateScript in $arrPrivateScript) {
    . (Join-Path -Path (Join-Path -Path $strModuleRoot -ChildPath 'Private') -ChildPath $strPrivateScript)
}

. (Join-Path -Path (Join-Path -Path $strModuleRoot -ChildPath 'Public') -ChildPath 'Export-IntuneDeviceComplianceReport.ps1')

Export-ModuleMember -Function 'Export-IntuneDeviceComplianceReport'
