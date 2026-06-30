function Export-IntuneDeviceComplianceReport {
    # .SYNOPSIS
    # Exports Microsoft Intune device compliance setting status to a CSV file.
    #
    # .DESCRIPTION
    # Exports one CSV row per Intune managed device through Microsoft Graph.
    # Fixed device columns are followed by dynamic compliance setting columns
    # qualified by policy display name. The command validates the export path
    # before module checks, authentication, or Graph requests. Recoverable
    # per-device and per-policy collection failures are represented in the CSV
    # through CollectionStatus, CollectionWarnings, and collectionFailed cells.
    #
    # .PARAMETER ExportPath
    # Destination path for the generated CSV file.
    #
    # .PARAMETER Force
    # Allows overwriting an existing file at ExportPath.
    #
    # .PARAMETER CreateParentDirectory
    # Creates the parent directory for ExportPath when it is missing.
    #
    # .PARAMETER SkipModuleUpdateCheck
    # Skips the advisory PowerShell Gallery update check for required modules.
    #
    # .PARAMETER FailOnPartial
    # Writes the CSV and then throws a terminating error when any row is partial
    # or failed.
    #
    # .PARAMETER UseDeviceAuthentication
    # Uses delegated device code authentication with Microsoft Graph PowerShell.
    #
    # .PARAMETER ManagedIdentity
    # Uses managed identity authentication with Microsoft Graph PowerShell.
    #
    # .PARAMETER ManagedIdentityClientId
    # User-assigned managed identity client ID. Valid only with ManagedIdentity.
    #
    # .PARAMETER TenantId
    # Tenant identifier for certificate-based app-only authentication.
    #
    # .PARAMETER ApplicationId
    # Application client ID for certificate-based app-only authentication.
    #
    # .PARAMETER CertificateThumbprint
    # Certificate thumbprint for certificate-based app-only authentication.
    #
    # .PARAMETER Environment
    # Microsoft Graph PowerShell environment name.
    #
    # .PARAMETER MaxRetryCount
    # Maximum retry attempts after the first Microsoft Graph request attempt.
    #
    # .PARAMETER InitialRetryDelaySeconds
    # Initial exponential-backoff delay when Graph does not provide Retry-After.
    #
    # .PARAMETER MaximumRetryDelaySeconds
    # Maximum computed exponential-backoff delay when Graph does not provide
    # Retry-After.
    #
    # .EXAMPLE
    # Export-IntuneDeviceComplianceReport -ExportPath 'C:\Temp\IntuneDeviceCompliance.csv'
    # # Exports the report using delegated interactive authentication.
    #
    # .EXAMPLE
    # Export-IntuneDeviceComplianceReport -ExportPath 'C:\Temp\IntuneDeviceCompliance.csv' -UseDeviceAuthentication
    # # Exports the report using delegated device code authentication.
    #
    # .EXAMPLE
    # Export-IntuneDeviceComplianceReport -ExportPath 'C:\Temp\IntuneDeviceCompliance.csv' -ManagedIdentity
    # # Exports the report using managed identity authentication.
    #
    # .EXAMPLE
    # Export-IntuneDeviceComplianceReport -ExportPath 'C:\Temp\IntuneDeviceCompliance.csv' -TenantId 'contoso.onmicrosoft.com' -ApplicationId '00000000-0000-0000-0000-000000000000' -CertificateThumbprint '0123456789ABCDEF0123456789ABCDEF01234567'
    # # Exports the report using certificate-based app-only authentication.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Void. The command writes a CSV file and does not emit report rows to
    # the success stream during normal operation.
    #
    # .NOTES
    # Version: 1.0.20260629.1
    # Positional parameters are supported only for ExportPath.
    #
    [CmdletBinding(DefaultParameterSetName = 'DelegatedInteractive', PositionalBinding = $false)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$ExportPath,

        [switch]$Force,

        [switch]$CreateParentDirectory,

        [switch]$SkipModuleUpdateCheck,

        [switch]$FailOnPartial,

        [Parameter(Mandatory = $true, ParameterSetName = 'DelegatedDeviceCode')]
        [switch]$UseDeviceAuthentication,

        [Parameter(Mandatory = $true, ParameterSetName = 'ManagedIdentity')]
        [switch]$ManagedIdentity,

        [Parameter(ParameterSetName = 'ManagedIdentity')]
        [string]$ManagedIdentityClientId,

        [Parameter(Mandatory = $true, ParameterSetName = 'ApplicationCertificate')]
        [ValidateNotNullOrEmpty()]
        [string]$TenantId,

        [Parameter(Mandatory = $true, ParameterSetName = 'ApplicationCertificate')]
        [ValidateNotNullOrEmpty()]
        [string]$ApplicationId,

        [Parameter(Mandatory = $true, ParameterSetName = 'ApplicationCertificate')]
        [ValidateNotNullOrEmpty()]
        [string]$CertificateThumbprint,

        [string]$Environment,

        [ValidateRange(0, 10)]
        [int]$MaxRetryCount = 5,

        [ValidateRange(1, 300)]
        [int]$InitialRetryDelaySeconds = 2,

        [ValidateRange(1, 3600)]
        [int]$MaximumRetryDelaySeconds = 60
    )

    if ($MaximumRetryDelaySeconds -lt $InitialRetryDelaySeconds) {
        throw 'MaximumRetryDelaySeconds must be greater than or equal to InitialRetryDelaySeconds.'
    }

    $script:IntuneComplianceReportGraphRetryCount = 0
    $objResolvedExportPath = Resolve-IntuneComplianceExportPath `
        -ExportPath $ExportPath `
        -Force:$Force `
        -CreateParentDirectory:$CreateParentDirectory

    $objRequiredModule = Test-IntuneComplianceRequiredModule
    $intMissingModuleCount = $objRequiredModule.MissingModules.Count
    $intOutOfDateModuleCount = 0

    if (-not $SkipModuleUpdateCheck) {
        $objModuleUpdate = Test-IntuneComplianceModuleUpdate `
            -InstalledModuleTable $objRequiredModule.InstalledModuleTable
        $intOutOfDateModuleCount = $objModuleUpdate.OutOfDateModules.Count
    }

    Import-IntuneComplianceGraphAuthentication
    Initialize-IntuneComplianceGraphEnvironment -Environment $Environment

    Connect-IntuneComplianceGraph `
        -ParameterSetName $PSCmdlet.ParameterSetName `
        -UseDeviceAuthentication:$UseDeviceAuthentication `
        -ManagedIdentity:$ManagedIdentity `
        -ManagedIdentityClientId $ManagedIdentityClientId `
        -TenantId $TenantId `
        -ApplicationId $ApplicationId `
        -CertificateThumbprint $CertificateThumbprint `
        -Environment $Environment

    $arrManagedDevice = @(
        Get-IntuneComplianceManagedDevice `
            -MaxRetryCount $MaxRetryCount `
            -InitialRetryDelaySeconds $InitialRetryDelaySeconds `
            -MaximumRetryDelaySeconds $MaximumRetryDelaySeconds
    )

    if ($arrManagedDevice.Count -eq 0) {
        Write-Warning 'No Intune managed devices were returned. Exporting a header-only CSV.'
    }

    $arrDeviceCompliance = @(
        Get-IntuneComplianceDeviceModel `
            -ManagedDevice $arrManagedDevice `
            -MaxRetryCount $MaxRetryCount `
            -InitialRetryDelaySeconds $InitialRetryDelaySeconds `
            -MaximumRetryDelaySeconds $MaximumRetryDelaySeconds
    )

    $arrDynamicColumn = @(
        Get-IntuneComplianceDynamicColumn -DeviceModel $arrDeviceCompliance
    )

    $arrReportRow = @(
        ConvertTo-IntuneComplianceReportRow `
            -DeviceModel $arrDeviceCompliance `
            -DynamicColumn $arrDynamicColumn
    )

    Export-IntuneComplianceCsv `
        -ExportPath $objResolvedExportPath.ExportPath `
        -ParentDirectory $objResolvedExportPath.ParentDirectory `
        -ReportRow $arrReportRow `
        -ColumnName (Get-IntuneComplianceReportColumnName -DynamicColumn $arrDynamicColumn)

    $arrPartialDevice = @(
        $arrDeviceCompliance |
            Where-Object { ($_.CollectionStatus -eq 'Partial') -or ($_.CollectionStatus -eq 'Failed') }
    )

    if ($arrPartialDevice.Count -gt 0) {
        Write-Warning ('Export completed with partial or failed compliance collection for {0} device(s).' -f $arrPartialDevice.Count)
    }

    Write-IntuneComplianceRunSummary `
        -ManagedDeviceCount $arrManagedDevice.Count `
        -ExportedDeviceCount $arrReportRow.Count `
        -PartialDeviceCount $arrPartialDevice.Count `
        -MissingModuleCount $intMissingModuleCount `
        -OutOfDateModuleCount $intOutOfDateModuleCount `
        -GraphRetryCount $script:IntuneComplianceReportGraphRetryCount `
        -ExportPath $objResolvedExportPath.ExportPath

    if (($FailOnPartial) -and ($arrPartialDevice.Count -gt 0)) {
        throw ('Compliance report exported, but {0} device row(s) had partial or failed collection.' -f $arrPartialDevice.Count)
    }
}
