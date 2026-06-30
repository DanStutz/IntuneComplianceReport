function Get-IntuneComplianceObjectProperty {
    # .SYNOPSIS
    # Reads a property or dictionary value from an object.
    #
    # .DESCRIPTION
    # Returns a named property value from a PSCustomObject, Microsoft Graph
    # response object, or dictionary. Missing properties return null so callers
    # can normalize optional Graph fields without throwing under strict mode.
    #
    # .PARAMETER InputObject
    # The object to inspect.
    #
    # .PARAMETER Name
    # The property or dictionary key name to read.
    #
    # .EXAMPLE
    # Get-IntuneComplianceObjectProperty -InputObject $objDevice -Name 'id'
    # # Returns the id value when present.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Object. The property value, or null when absent.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([object])]
    param(
        [AllowNull()]
        [object]$InputObject,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Name
    )

    if ($null -eq $InputObject) {
        return $null
    }

    if ($InputObject -is [System.Collections.IDictionary]) {
        if ($InputObject.Contains($Name)) {
            return $InputObject[$Name]
        }

        return $null
    }

    $objProperty = $InputObject.PSObject.Properties[$Name]
    if ($null -eq $objProperty) {
        return $null
    }

    return $objProperty.Value
}

function ConvertTo-IntuneComplianceString {
    # .SYNOPSIS
    # Converts optional values to strings for report output.
    #
    # .DESCRIPTION
    # Converts null values to an empty string and all other values to strings.
    # This keeps CSV fixed columns deterministic while preserving returned Graph
    # state text for dynamic setting columns.
    #
    # .PARAMETER Value
    # The value to convert.
    #
    # .EXAMPLE
    # ConvertTo-IntuneComplianceString -Value $objDevice.deviceName
    # # Returns a string value for CSV output.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.String. The converted value.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([string])]
    param(
        [AllowNull()]
        [object]$Value
    )

    if ($null -eq $Value) {
        return ''
    }

    return ([string]$Value)
}

function Resolve-IntuneComplianceExportPath {
    # .SYNOPSIS
    # Validates and resolves the CSV export destination.
    #
    # .DESCRIPTION
    # Resolves ExportPath to an absolute FileSystem provider path, validates
    # parent-directory and overwrite behavior, creates the parent directory when
    # requested, and verifies writeability with a unique temporary file.
    #
    # .PARAMETER ExportPath
    # Destination path for the generated CSV file.
    #
    # .PARAMETER Force
    # Allows overwriting an existing file at ExportPath.
    #
    # .PARAMETER CreateParentDirectory
    # Creates the parent directory when it is missing.
    #
    # .EXAMPLE
    # Resolve-IntuneComplianceExportPath -ExportPath '.\report.csv'
    # # Returns resolved export path metadata.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Management.Automation.PSCustomObject. Resolved export path metadata.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ExportPath,

        [switch]$Force,

        [switch]$CreateParentDirectory
    )

    try {
        $strResolvedExportPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ExportPath)
    } catch {
        Write-Debug -Message ('ExportPath resolution failed: {0}' -f $_.Exception.GetType().FullName)
        throw ('ExportPath must resolve to an absolute FileSystem provider path. Path: {0}' -f $ExportPath)
    }

    $strParentDirectory = [System.IO.Path]::GetDirectoryName($strResolvedExportPath)
    if ([string]::IsNullOrWhiteSpace($strParentDirectory)) {
        throw ('ExportPath must include a valid parent directory. Path: {0}' -f $ExportPath)
    }

    if (-not (Test-Path -LiteralPath $strParentDirectory -PathType Container)) {
        if (-not $CreateParentDirectory) {
            throw ('The parent directory for ExportPath does not exist: {0}' -f $strParentDirectory)
        }

        try {
            [void]([System.IO.Directory]::CreateDirectory($strParentDirectory))
        } catch {
            Write-Debug -Message ('Parent directory creation failed: {0}' -f $_.Exception.GetType().FullName)
            throw
        }
    }

    if ((Test-Path -LiteralPath $strResolvedExportPath -PathType Leaf) -and (-not $Force)) {
        throw ('ExportPath already exists. Use -Force to overwrite it: {0}' -f $strResolvedExportPath)
    }

    Test-IntuneCompliancePathWriteability -ParentDirectory $strParentDirectory

    return [pscustomobject]@{
        ExportPath = $strResolvedExportPath
        ParentDirectory = $strParentDirectory
    }
}

function Test-IntuneCompliancePathWriteability {
    # .SYNOPSIS
    # Verifies that a directory can receive a new file.
    #
    # .DESCRIPTION
    # Creates and removes a uniquely named temporary file in the destination
    # directory. The target export path is never used for this probe, so existing
    # destination files are not truncated during validation.
    #
    # .PARAMETER ParentDirectory
    # The resolved FileSystem directory to probe.
    #
    # .EXAMPLE
    # Test-IntuneCompliancePathWriteability -ParentDirectory 'C:\Temp'
    # # Throws if the directory is not writable.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Void. The function throws on failure.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ParentDirectory
    )

    $strProbePath = [System.IO.Path]::Combine(
        $ParentDirectory,
        ('IntuneComplianceReport.{0}.tmp' -f ([System.Guid]::NewGuid().ToString('N')))
    )
    $objFileStream = $null

    try {
        $objFileStream = [System.IO.File]::Open(
            $strProbePath,
            [System.IO.FileMode]::CreateNew,
            [System.IO.FileAccess]::Write,
            [System.IO.FileShare]::None
        )
    } catch {
        Write-Debug -Message ('Writeability probe failed: {0}' -f $_.Exception.GetType().FullName)
        throw ('The export directory is not writable: {0}' -f $ParentDirectory)
    } finally {
        if ($null -ne $objFileStream) {
            $objFileStream.Dispose()
        }

        if (Test-Path -LiteralPath $strProbePath -PathType Leaf) {
            Remove-Item -LiteralPath $strProbePath -Force -ErrorAction SilentlyContinue
        }
    }
}

function Test-IntuneComplianceRequiredModule {
    # .SYNOPSIS
    # Checks required PowerShell module installation.
    #
    # .DESCRIPTION
    # Uses the vendored PowerShell_Resources helper functions to retrieve and
    # validate Microsoft.Graph.Authentication before the command imports Graph
    # or attempts authentication.
    #
    # .EXAMPLE
    # Test-IntuneComplianceRequiredModule
    # # Returns required module state or throws when missing.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Management.Automation.PSCustomObject. Required module check state.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([pscustomobject])]
    param()

    $hashtableInstalledModule = @{
        'Microsoft.Graph.Authentication' = @()
    }
    $intReturnCode = Get-PowerShellModuleUsingHashtable `
        -ReferenceToHashtable ([ref]$hashtableInstalledModule) `
        -DoNotCheckPowerShellVersion

    if ($intReturnCode -ne 0) {
        throw 'Failed to inspect installed PowerShell modules before Microsoft Graph authentication.'
    }

    $arrMissingModule = @()
    $strMissingModuleMessage = (
        'Microsoft.Graph.Authentication module not found. Supported PowerShell versions are Windows PowerShell 5.1 and PowerShell 7.4.x, 7.5.x, and 7.6.x. ' +
        'Install it with: Install-Module Microsoft.Graph.Authentication -Scope CurrentUser. ' +
        'Installing the full Microsoft.Graph module is also acceptable when it installs Microsoft.Graph.Authentication.'
    )
    $hashtableCustomMessage = @{
        $strMissingModuleMessage = @('Microsoft.Graph.Authentication')
    }

    $boolInstalled = Test-PowerShellModuleInstalledUsingHashtable `
        -HashtableOfInstalledModules $hashtableInstalledModule `
        -HashtableOfCustomNotInstalledMessages $hashtableCustomMessage `
        -ReferenceToArrayOfMissingModules ([ref]$arrMissingModule)

    if (-not $boolInstalled) {
        throw $strMissingModuleMessage
    }

    return [pscustomobject]@{
        InstalledModuleTable = $hashtableInstalledModule
        MissingModules = [string[]]$arrMissingModule
    }
}

function Test-IntuneComplianceModuleUpdate {
    # .SYNOPSIS
    # Performs the advisory module update check.
    #
    # .DESCRIPTION
    # Uses the vendored PowerShell_Resources update helper to check whether a
    # newer Microsoft.Graph.Authentication version is available. Repository
    # failures are non-fatal and produce a warning.
    #
    # .PARAMETER InstalledModuleTable
    # Hashtable populated by Test-IntuneComplianceRequiredModule.
    #
    # .EXAMPLE
    # Test-IntuneComplianceModuleUpdate -InstalledModuleTable $hashtableModule
    # # Returns update-check state.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Management.Automation.PSCustomObject. Update-check state.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNull()]
        [hashtable]$InstalledModuleTable
    )

    $arrMissingModule = @()
    $arrOutOfDateModule = @()
    $strUpdateMessage = (
        'A newer version of Microsoft.Graph.Authentication may be available. ' +
        'Update with: Install-Module Microsoft.Graph.Authentication -Scope CurrentUser -Force.'
    )
    $hashtableCustomUpdateMessage = @{
        $strUpdateMessage = @('Microsoft.Graph.Authentication')
    }
    $hashtableCustomMissingMessage = @{}

    try {
        $boolUpdateCheckResult = Test-PowerShellModuleUpdatesAvailableUsingHashtable `
            -ReferenceToHashtableOfInstalledModules ([ref]$InstalledModuleTable) `
            -ThrowWarningIfModuleNotUpToDate `
            -ReferenceToHashtableOfCustomNotInstalledMessages ([ref]$hashtableCustomMissingMessage) `
            -ReferenceToHashtableOfCustomNotUpToDateMessages ([ref]$hashtableCustomUpdateMessage) `
            -ReferenceToArrayOfMissingModules ([ref]$arrMissingModule) `
            -ReferenceToArrayOfOutOfDateModules ([ref]$arrOutOfDateModule) `
            -DoNotCheckPowerShellVersion
        [void]$boolUpdateCheckResult
    } catch {
        Write-Debug -Message ('Module update check failed: {0}' -f $_.Exception.GetType().FullName)
        Write-Warning -Message 'Unable to complete the advisory PowerShell Gallery update check. Continuing with the installed Microsoft.Graph.Authentication module.'
    }

    return [pscustomobject]@{
        MissingModules = [string[]]$arrMissingModule
        OutOfDateModules = [string[]]$arrOutOfDateModule
    }
}

function Import-IntuneComplianceGraphAuthentication {
    # .SYNOPSIS
    # Imports Microsoft.Graph.Authentication.
    #
    # .DESCRIPTION
    # Imports the Graph authentication module after the required-module preflight
    # succeeds. Import failures are fatal because the command cannot authenticate
    # or issue Graph requests without the module.
    #
    # .EXAMPLE
    # Import-IntuneComplianceGraphAuthentication
    # # Imports Microsoft.Graph.Authentication.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Void. The function throws on failure.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([void])]
    param()

    try {
        [void](& $script:IntuneComplianceReportImportModuleCommand -Name 'Microsoft.Graph.Authentication')
    } catch {
        Write-Debug -Message ('Importing Microsoft.Graph.Authentication failed: {0}' -f $_.Exception.GetType().FullName)
        throw 'Microsoft.Graph.Authentication is installed but could not be imported.'
    }
}

function Initialize-IntuneComplianceGraphEnvironment {
    # .SYNOPSIS
    # Initializes the Microsoft Graph base URI.
    #
    # .DESCRIPTION
    # Uses the requested Microsoft Graph PowerShell environment, when supplied,
    # to build an absolute v1.0 Graph base URI. Without Environment, the global
    # cloud v1.0 endpoint is used.
    #
    # .PARAMETER Environment
    # Microsoft Graph PowerShell environment name.
    #
    # .EXAMPLE
    # Initialize-IntuneComplianceGraphEnvironment -Environment 'Global'
    # # Initializes the Graph base URI.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Void. The function updates script-scoped module state.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([void])]
    param(
        [AllowNull()]
        [AllowEmptyString()]
        [string]$Environment
    )

    $script:IntuneComplianceReportGraphBaseUri = 'https://graph.microsoft.com/v1.0'

    if ([string]::IsNullOrWhiteSpace($Environment)) {
        return
    }

    $objEnvironment = & $script:IntuneComplianceReportGetMgEnvironmentCommand -Name $Environment
    $strGraphEndpoint = ConvertTo-IntuneComplianceString -Value (
        Get-IntuneComplianceObjectProperty -InputObject $objEnvironment -Name 'GraphEndpoint'
    )

    if ([string]::IsNullOrWhiteSpace($strGraphEndpoint)) {
        $strGraphEndpoint = ConvertTo-IntuneComplianceString -Value (
            Get-IntuneComplianceObjectProperty -InputObject $objEnvironment -Name 'GraphUrl'
        )
    }

    if ([string]::IsNullOrWhiteSpace($strGraphEndpoint)) {
        throw ('Unable to determine the Graph endpoint for environment {0}.' -f $Environment)
    }

    $script:IntuneComplianceReportGraphBaseUri = ('{0}/v1.0' -f $strGraphEndpoint.TrimEnd('/'))
}

function Connect-IntuneComplianceGraph {
    # .SYNOPSIS
    # Authenticates to Microsoft Graph.
    #
    # .DESCRIPTION
    # Builds the Connect-MgGraph parameter table for the selected authentication
    # parameter set and invokes the script-scoped Graph connection delegate.
    #
    # .PARAMETER ParameterSetName
    # The public command parameter set selected by PowerShell.
    #
    # .PARAMETER UseDeviceAuthentication
    # Indicates delegated device code authentication.
    #
    # .PARAMETER ManagedIdentity
    # Indicates managed identity authentication.
    #
    # .PARAMETER ManagedIdentityClientId
    # User-assigned managed identity client ID.
    #
    # .PARAMETER TenantId
    # Tenant identifier for app-only certificate authentication.
    #
    # .PARAMETER ApplicationId
    # Application client ID for app-only certificate authentication.
    #
    # .PARAMETER CertificateThumbprint
    # Certificate thumbprint for app-only certificate authentication.
    #
    # .PARAMETER Environment
    # Microsoft Graph PowerShell environment name.
    #
    # .EXAMPLE
    # Connect-IntuneComplianceGraph -ParameterSetName DelegatedInteractive
    # # Connects using delegated interactive authentication.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Void. The function throws on failure.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ParameterSetName,

        [switch]$UseDeviceAuthentication,

        [switch]$ManagedIdentity,

        [AllowNull()]
        [AllowEmptyString()]
        [string]$ManagedIdentityClientId,

        [AllowNull()]
        [AllowEmptyString()]
        [string]$TenantId,

        [AllowNull()]
        [AllowEmptyString()]
        [string]$ApplicationId,

        [AllowNull()]
        [AllowEmptyString()]
        [string]$CertificateThumbprint,

        [AllowNull()]
        [AllowEmptyString()]
        [string]$Environment
    )

    $hashtableConnectParameter = @{}
    if (-not [string]::IsNullOrWhiteSpace($Environment)) {
        $hashtableConnectParameter['Environment'] = $Environment
    }

    switch ($ParameterSetName) {
        'DelegatedInteractive' {
            $hashtableConnectParameter['Scopes'] = @(
                'DeviceManagementManagedDevices.Read.All',
                'DeviceManagementConfiguration.Read.All'
            )
            $hashtableConnectParameter['ContextScope'] = 'Process'
            $hashtableConnectParameter['NoWelcome'] = $true
            break
        }
        'DelegatedDeviceCode' {
            $hashtableConnectParameter['Scopes'] = @(
                'DeviceManagementManagedDevices.Read.All',
                'DeviceManagementConfiguration.Read.All'
            )
            $hashtableConnectParameter['UseDeviceAuthentication'] = $UseDeviceAuthentication.IsPresent
            $hashtableConnectParameter['ContextScope'] = 'Process'
            $hashtableConnectParameter['NoWelcome'] = $true
            break
        }
        'ManagedIdentity' {
            $hashtableConnectParameter['Identity'] = $ManagedIdentity.IsPresent
            if (-not [string]::IsNullOrWhiteSpace($ManagedIdentityClientId)) {
                $hashtableConnectParameter['ClientId'] = $ManagedIdentityClientId
            }
            break
        }
        'ApplicationCertificate' {
            $hashtableConnectParameter['TenantId'] = $TenantId
            $hashtableConnectParameter['ClientId'] = $ApplicationId
            $hashtableConnectParameter['CertificateThumbprint'] = $CertificateThumbprint
            break
        }
        default {
            throw ('Unsupported authentication parameter set: {0}' -f $ParameterSetName)
        }
    }

    try {
        [void](& $script:IntuneComplianceReportConnectMgGraphCommand -Parameter $hashtableConnectParameter)
    } catch {
        Write-Debug -Message ('Connect-MgGraph failed: {0}' -f $_.Exception.GetType().FullName)
        throw
    }
}

function Resolve-IntuneComplianceGraphUri {
    # .SYNOPSIS
    # Builds an absolute Microsoft Graph v1.0 URI.
    #
    # .DESCRIPTION
    # Centralizes Microsoft Graph v1.0 URI construction. Absolute next-link URIs
    # are returned unchanged so paging follows Graph-provided links exactly.
    #
    # .PARAMETER ResourcePath
    # Relative Graph resource path or absolute next-link URI.
    #
    # .EXAMPLE
    # Resolve-IntuneComplianceGraphUri -ResourcePath '/deviceManagement/managedDevices'
    # # Returns an absolute v1.0 Graph URI.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.String. Absolute Graph URI.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ResourcePath
    )

    if ($ResourcePath -match '^https?://') {
        return $ResourcePath
    }

    return ('{0}/{1}' -f $script:IntuneComplianceReportGraphBaseUri.TrimEnd('/'), $ResourcePath.TrimStart('/'))
}

function Get-IntuneComplianceManagedDevice {
    # .SYNOPSIS
    # Retrieves Intune managed devices.
    #
    # .DESCRIPTION
    # Retrieves all pages of Intune managed devices using the fixed report field
    # selection and no operating-system filter.
    #
    # .PARAMETER MaxRetryCount
    # Maximum retry attempts after the first Graph request attempt.
    #
    # .PARAMETER InitialRetryDelaySeconds
    # Initial exponential-backoff delay in seconds.
    #
    # .PARAMETER MaximumRetryDelaySeconds
    # Maximum computed backoff delay in seconds.
    #
    # .EXAMPLE
    # Get-IntuneComplianceManagedDevice -MaxRetryCount 5 -InitialRetryDelaySeconds 2 -MaximumRetryDelaySeconds 60
    # # Streams managed device objects.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Object. Managed device objects streamed one at a time.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([object])]
    param(
        [ValidateRange(0, 10)]
        [int]$MaxRetryCount = 5,

        [ValidateRange(1, 300)]
        [int]$InitialRetryDelaySeconds = 2,

        [ValidateRange(1, 3600)]
        [int]$MaximumRetryDelaySeconds = 60
    )

    $strUri = Resolve-IntuneComplianceGraphUri `
        -ResourcePath '/deviceManagement/managedDevices?$select=id,deviceName,userPrincipalName,complianceState,lastSyncDateTime,operatingSystem,osVersion'

    Get-IntuneComplianceGraphCollection `
        -Uri $strUri `
        -MaxRetryCount $MaxRetryCount `
        -InitialRetryDelaySeconds $InitialRetryDelaySeconds `
        -MaximumRetryDelaySeconds $MaximumRetryDelaySeconds
}

function Get-IntuneComplianceGraphCollection {
    # .SYNOPSIS
    # Retrieves all pages from a Graph collection.
    #
    # .DESCRIPTION
    # Requests the initial URI, streams each value item in order, and follows
    # Graph-provided @odata.nextLink values exactly until paging is complete.
    #
    # .PARAMETER Uri
    # Initial collection URI or Graph next-link URI.
    #
    # .PARAMETER MaxRetryCount
    # Maximum retry attempts after the first Graph request attempt.
    #
    # .PARAMETER InitialRetryDelaySeconds
    # Initial exponential-backoff delay in seconds.
    #
    # .PARAMETER MaximumRetryDelaySeconds
    # Maximum computed backoff delay in seconds.
    #
    # .EXAMPLE
    # Get-IntuneComplianceGraphCollection -Uri $strUri
    # # Streams all collection items.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Object. Collection items streamed one at a time.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([object])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Uri,

        [ValidateRange(0, 10)]
        [int]$MaxRetryCount = 5,

        [ValidateRange(1, 300)]
        [int]$InitialRetryDelaySeconds = 2,

        [ValidateRange(1, 3600)]
        [int]$MaximumRetryDelaySeconds = 60
    )

    $strNextUri = $Uri
    while (-not [string]::IsNullOrWhiteSpace($strNextUri)) {
        $objPage = Invoke-IntuneComplianceGraphRequest `
            -Method 'GET' `
            -Uri $strNextUri `
            -MaxRetryCount $MaxRetryCount `
            -InitialRetryDelaySeconds $InitialRetryDelaySeconds `
            -MaximumRetryDelaySeconds $MaximumRetryDelaySeconds

        $objValue = Get-IntuneComplianceObjectProperty -InputObject $objPage -Name 'value'
        if ($null -ne $objValue) {
            foreach ($objItem in @($objValue)) {
                $objItem
            }
        }

        $strNextUri = ConvertTo-IntuneComplianceString -Value (
            Get-IntuneComplianceObjectProperty -InputObject $objPage -Name '@odata.nextLink'
        )
    }
}

function Invoke-IntuneComplianceGraphRequest {
    # .SYNOPSIS
    # Invokes a retry-aware Microsoft Graph request.
    #
    # .DESCRIPTION
    # Calls Invoke-MgGraphRequest through the module request delegate, retries
    # throttled and transient failures, honors Retry-After, and throws sanitized
    # request context when a request is permanent or retries are exhausted.
    #
    # .PARAMETER Method
    # HTTP method to use.
    #
    # .PARAMETER Uri
    # Absolute or relative Microsoft Graph request URI.
    #
    # .PARAMETER MaxRetryCount
    # Maximum retry attempts after the first request attempt.
    #
    # .PARAMETER InitialRetryDelaySeconds
    # Initial exponential-backoff delay in seconds.
    #
    # .PARAMETER MaximumRetryDelaySeconds
    # Maximum computed backoff delay in seconds.
    #
    # .EXAMPLE
    # Invoke-IntuneComplianceGraphRequest -Method GET -Uri $strUri
    # # Invokes a Graph GET request with retry handling.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Object. The Graph response object.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([object])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet('GET', 'POST', 'PATCH', 'PUT', 'DELETE')]
        [string]$Method,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Uri,

        [ValidateRange(0, 10)]
        [int]$MaxRetryCount = 5,

        [ValidateRange(1, 300)]
        [int]$InitialRetryDelaySeconds = 2,

        [ValidateRange(1, 3600)]
        [int]$MaximumRetryDelaySeconds = 60
    )

    $intAttemptIndex = 0
    while ($intAttemptIndex -le $MaxRetryCount) {
        try {
            $hashtableRequestParameter = @{
                Method = $Method
                Uri = $Uri
            }

            return (& $script:IntuneComplianceReportInvokeMgGraphRequestCommand -Parameter $hashtableRequestParameter)
        } catch {
            $objErrorDetail = Get-IntuneComplianceGraphErrorDetail -ErrorRecord $_
            $boolRetryable = Test-IntuneComplianceGraphRetry -GraphErrorDetail $objErrorDetail

            if ((-not $boolRetryable) -or ($intAttemptIndex -ge $MaxRetryCount)) {
                $errorRecord = Get-IntuneComplianceGraphErrorRecord `
                    -Method $Method `
                    -Uri $Uri `
                    -GraphErrorDetail $objErrorDetail `
                    -Attempts ($intAttemptIndex + 1) `
                    -InnerErrorRecord $_
                throw $errorRecord
            }

            $intDelaySecond = Resolve-IntuneComplianceRetryDelay `
                -GraphErrorDetail $objErrorDetail `
                -RetryAttemptIndex $intAttemptIndex `
                -InitialRetryDelaySeconds $InitialRetryDelaySeconds `
                -MaximumRetryDelaySeconds $MaximumRetryDelaySeconds

            $script:IntuneComplianceReportGraphRetryCount++

            if ($VerbosePreference -ne [System.Management.Automation.ActionPreference]::SilentlyContinue) {
                Write-Verbose -Message (
                    'Retrying Graph request attempt {0} for {1} {2}; status {3}; delay {4} second(s).' -f
                    ($intAttemptIndex + 1),
                    $Method,
                    (ConvertTo-IntuneComplianceSanitizedUri -Uri $Uri),
                    (ConvertTo-IntuneComplianceString -Value $objErrorDetail.StatusCode),
                    $intDelaySecond
                )
            }

            & $script:IntuneComplianceReportSleepCommand -Seconds $intDelaySecond
            $intAttemptIndex++
        }
    }
}

function Get-IntuneComplianceGraphErrorDetail {
    # .SYNOPSIS
    # Extracts sanitized Graph error details.
    #
    # .DESCRIPTION
    # Extracts status code, retry headers, Graph error codes, and request
    # identifiers from an ErrorRecord without exposing authorization headers or
    # response bodies.
    #
    # .PARAMETER ErrorRecord
    # ErrorRecord captured from a failed Graph request.
    #
    # .EXAMPLE
    # Get-IntuneComplianceGraphErrorDetail -ErrorRecord $_
    # # Returns normalized Graph error metadata.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Management.Automation.PSCustomObject. Sanitized error metadata.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNull()]
        [System.Management.Automation.ErrorRecord]$ErrorRecord
    )

    $objException = $ErrorRecord.Exception
    $intStatusCode = $null
    $objHeaders = $null
    $strGraphErrorCode = ''
    $strGraphRequestId = ''
    $strGraphClientRequestId = ''

    if (($null -ne $objException.Data) -and ($objException.Data.Contains('StatusCode'))) {
        $intStatusCode = [int]$objException.Data['StatusCode']
    }

    if (($null -ne $objException.Data) -and ($objException.Data.Contains('Headers'))) {
        $objHeaders = $objException.Data['Headers']
    }

    if (($null -ne $objException.Data) -and ($objException.Data.Contains('GraphErrorCode'))) {
        $strGraphErrorCode = ConvertTo-IntuneComplianceString -Value $objException.Data['GraphErrorCode']
    }

    if (($null -ne $objException.Data) -and ($objException.Data.Contains('GraphRequestId'))) {
        $strGraphRequestId = ConvertTo-IntuneComplianceString -Value $objException.Data['GraphRequestId']
    }

    if (($null -ne $objException.Data) -and ($objException.Data.Contains('GraphClientRequestId'))) {
        $strGraphClientRequestId = ConvertTo-IntuneComplianceString -Value $objException.Data['GraphClientRequestId']
    }

    $objResponse = Get-IntuneComplianceObjectProperty -InputObject $objException -Name 'Response'
    if ($null -ne $objResponse) {
        if ($null -eq $intStatusCode) {
            $objStatusCode = Get-IntuneComplianceObjectProperty -InputObject $objResponse -Name 'StatusCode'
            if ($null -ne $objStatusCode) {
                $intStatusCode = [int]$objStatusCode
            }
        }

        if ($null -eq $objHeaders) {
            $objHeaders = Get-IntuneComplianceObjectProperty -InputObject $objResponse -Name 'Headers'
        }
    }

    $strRetryAfter = Get-IntuneComplianceHeaderValue -Header $objHeaders -Name 'Retry-After'
    $intRetryAfterSecond = $null
    if (-not [string]::IsNullOrWhiteSpace($strRetryAfter)) {
        $intParsedSecond = 0
        if ([int]::TryParse($strRetryAfter, [ref]$intParsedSecond)) {
            if ($intParsedSecond -ge 0) {
                $intRetryAfterSecond = $intParsedSecond
            }
        } else {
            $dateRetryAfter = [System.DateTimeOffset]::MinValue
            if ([System.DateTimeOffset]::TryParse($strRetryAfter, [ref]$dateRetryAfter)) {
                $dblDelaySecond = ($dateRetryAfter - [System.DateTimeOffset]::UtcNow).TotalSeconds
                $intRetryAfterSecond = [Math]::Max(0, [int][Math]::Ceiling($dblDelaySecond))
            }
        }
    }

    if ([string]::IsNullOrWhiteSpace($strGraphRequestId)) {
        $strGraphRequestId = Get-IntuneComplianceHeaderValue -Header $objHeaders -Name 'request-id'
    }

    if ([string]::IsNullOrWhiteSpace($strGraphClientRequestId)) {
        $strGraphClientRequestId = Get-IntuneComplianceHeaderValue -Header $objHeaders -Name 'client-request-id'
    }

    $strErrorDetails = ''
    if ($null -ne $ErrorRecord.ErrorDetails) {
        $strErrorDetails = ConvertTo-IntuneComplianceString -Value $ErrorRecord.ErrorDetails.Message
    }
    if (-not [string]::IsNullOrWhiteSpace($strErrorDetails)) {
        try {
            $objGraphErrorBody = ConvertFrom-Json -InputObject $strErrorDetails -ErrorAction Stop
            $objError = Get-IntuneComplianceObjectProperty -InputObject $objGraphErrorBody -Name 'error'
            if ([string]::IsNullOrWhiteSpace($strGraphErrorCode)) {
                $strGraphErrorCode = ConvertTo-IntuneComplianceString -Value (
                    Get-IntuneComplianceObjectProperty -InputObject $objError -Name 'code'
                )
            }

            $objInnerError = Get-IntuneComplianceObjectProperty -InputObject $objError -Name 'innerError'
            if ([string]::IsNullOrWhiteSpace($strGraphRequestId)) {
                $strGraphRequestId = ConvertTo-IntuneComplianceString -Value (
                    Get-IntuneComplianceObjectProperty -InputObject $objInnerError -Name 'request-id'
                )
            }

            if ([string]::IsNullOrWhiteSpace($strGraphClientRequestId)) {
                $strGraphClientRequestId = ConvertTo-IntuneComplianceString -Value (
                    Get-IntuneComplianceObjectProperty -InputObject $objInnerError -Name 'client-request-id'
                )
            }
        } catch {
            Write-Debug -Message ('Graph error body parsing skipped: {0}' -f $_.Exception.GetType().FullName)
        }
    }

    return [pscustomobject]@{
        StatusCode = $intStatusCode
        RetryAfterSeconds = $intRetryAfterSecond
        GraphErrorCode = $strGraphErrorCode
        GraphRequestId = $strGraphRequestId
        GraphClientRequestId = $strGraphClientRequestId
        ExceptionType = $objException.GetType().FullName
    }
}

function Get-IntuneComplianceHeaderValue {
    # .SYNOPSIS
    # Reads a response header value.
    #
    # .DESCRIPTION
    # Reads a header from a dictionary-like or object-like header collection
    # using case-insensitive matching.
    #
    # .PARAMETER Header
    # Header collection to inspect.
    #
    # .PARAMETER Name
    # Header name to read.
    #
    # .EXAMPLE
    # Get-IntuneComplianceHeaderValue -Header $headers -Name 'Retry-After'
    # # Returns the Retry-After value when present.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.String. Header value or an empty string.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([string])]
    param(
        [AllowNull()]
        [object]$Header,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Name
    )

    if ($null -eq $Header) {
        return ''
    }

    if ($Header -is [System.Collections.IDictionary]) {
        foreach ($objKey in $Header.Keys) {
            if (([string]$objKey).Equals($Name, [System.StringComparison]::OrdinalIgnoreCase)) {
                return (ConvertTo-IntuneComplianceString -Value $Header[$objKey])
            }
        }
    }

    $objProperty = $Header.PSObject.Properties |
        Where-Object { $_.Name.Equals($Name, [System.StringComparison]::OrdinalIgnoreCase) } |
        Select-Object -First 1

    if ($null -ne $objProperty) {
        return (ConvertTo-IntuneComplianceString -Value $objProperty.Value)
    }

    return ''
}

function Resolve-IntuneComplianceRetryDelay {
    # .SYNOPSIS
    # Resolves retry delay seconds.
    #
    # .DESCRIPTION
    # Honors Retry-After when available; otherwise computes bounded exponential
    # backoff and adds small injectable jitter.
    #
    # .PARAMETER GraphErrorDetail
    # Normalized Graph error detail object.
    #
    # .PARAMETER RetryAttemptIndex
    # Zero-based retry attempt index after the initial failed request.
    #
    # .PARAMETER InitialRetryDelaySeconds
    # Initial exponential-backoff delay in seconds.
    #
    # .PARAMETER MaximumRetryDelaySeconds
    # Maximum computed backoff delay in seconds.
    #
    # .EXAMPLE
    # Resolve-IntuneComplianceRetryDelay -GraphErrorDetail $objDetail -RetryAttemptIndex 0
    # # Returns delay seconds for the retry.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Int32. Delay seconds.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([int])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNull()]
        [pscustomobject]$GraphErrorDetail,

        [ValidateRange(0, 10)]
        [int]$RetryAttemptIndex,

        [ValidateRange(1, 300)]
        [int]$InitialRetryDelaySeconds = 2,

        [ValidateRange(1, 3600)]
        [int]$MaximumRetryDelaySeconds = 60
    )

    if ($null -ne $GraphErrorDetail.RetryAfterSeconds) {
        return ([Math]::Min($MaximumRetryDelaySeconds, [int]$GraphErrorDetail.RetryAfterSeconds))
    }

    $dblDelay = [double]$InitialRetryDelaySeconds * [Math]::Pow(2, $RetryAttemptIndex)
    $intDelay = [Math]::Min($MaximumRetryDelaySeconds, [int][Math]::Ceiling($dblDelay))
    $intJitter = [int](& $script:IntuneComplianceReportJitterCommand -MaximumSeconds 2)

    return ([Math]::Min($MaximumRetryDelaySeconds, ($intDelay + $intJitter)))
}

function Test-IntuneComplianceGraphRetry {
    # .SYNOPSIS
    # Tests whether a Graph failure should be retried.
    #
    # .DESCRIPTION
    # Identifies retryable throttling, transient service failures, request
    # timeout responses, and no-response network failures.
    #
    # .PARAMETER GraphErrorDetail
    # Normalized Graph error detail object.
    #
    # .EXAMPLE
    # Test-IntuneComplianceGraphRetry -GraphErrorDetail $objDetail
    # # Returns true when retryable.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Boolean. True when the failure should be retried.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNull()]
        [pscustomobject]$GraphErrorDetail
    )

    if ($null -eq $GraphErrorDetail.StatusCode) {
        return $true
    }

    $intStatusCode = [int]$GraphErrorDetail.StatusCode
    return ($intStatusCode -in @(408, 429, 500, 502, 503, 504))
}

function ConvertTo-IntuneComplianceSanitizedUri {
    # .SYNOPSIS
    # Converts a URI to sanitized request context.
    #
    # .DESCRIPTION
    # Removes query strings and keeps only the absolute path when possible so
    # error and verbose output do not include sensitive query values.
    #
    # .PARAMETER Uri
    # URI to sanitize.
    #
    # .EXAMPLE
    # ConvertTo-IntuneComplianceSanitizedUri -Uri $strUri
    # # Returns a sanitized path.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.String. Sanitized URI context.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Uri
    )

    if ($Uri -match '^https?://') {
        $uriParsed = [System.Uri]$Uri
        return $uriParsed.AbsolutePath
    }

    return (($Uri -split '\?', 2)[0])
}

function Get-IntuneComplianceGraphErrorRecord {
    # .SYNOPSIS
    # Creates a sanitized Graph ErrorRecord.
    #
    # .DESCRIPTION
    # Builds an ErrorRecord that includes method, sanitized URI, final status,
    # Graph identifiers, and attempt count while preserving the original
    # exception as the inner exception.
    #
    # .PARAMETER Method
    # HTTP method used by the request.
    #
    # .PARAMETER Uri
    # URI used by the request.
    #
    # .PARAMETER GraphErrorDetail
    # Sanitized Graph error detail object.
    #
    # .PARAMETER Attempts
    # Total number of attempts made.
    #
    # .PARAMETER InnerErrorRecord
    # Original ErrorRecord from the failed request.
    #
    # .EXAMPLE
    # Get-IntuneComplianceGraphErrorRecord -Method GET -Uri $strUri -GraphErrorDetail $objDetail -Attempts 1 -InnerErrorRecord $_
    # # Returns a sanitized ErrorRecord.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Management.Automation.ErrorRecord. Sanitized error record.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([System.Management.Automation.ErrorRecord])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Method,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Uri,

        [Parameter(Mandatory = $true)]
        [ValidateNotNull()]
        [pscustomobject]$GraphErrorDetail,

        [ValidateRange(1, 11)]
        [int]$Attempts,

        [Parameter(Mandatory = $true)]
        [ValidateNotNull()]
        [System.Management.Automation.ErrorRecord]$InnerErrorRecord
    )

    $strMessage = (
        'Microsoft Graph request failed. Method: {0}; Uri: {1}; StatusCode: {2}; GraphErrorCode: {3}; GraphRequestId: {4}; GraphClientRequestId: {5}; Attempts: {6}.' -f
        $Method,
        (ConvertTo-IntuneComplianceSanitizedUri -Uri $Uri),
        (ConvertTo-IntuneComplianceString -Value $GraphErrorDetail.StatusCode),
        (ConvertTo-IntuneComplianceString -Value $GraphErrorDetail.GraphErrorCode),
        (ConvertTo-IntuneComplianceString -Value $GraphErrorDetail.GraphRequestId),
        (ConvertTo-IntuneComplianceString -Value $GraphErrorDetail.GraphClientRequestId),
        $Attempts
    )

    $exception = [System.Exception]::new($strMessage, $InnerErrorRecord.Exception)
    return [System.Management.Automation.ErrorRecord]::new(
        $exception,
        'IntuneComplianceReport.GraphRequestFailed',
        [System.Management.Automation.ErrorCategory]::InvalidOperation,
        (ConvertTo-IntuneComplianceSanitizedUri -Uri $Uri)
    )
}

function Get-IntuneComplianceDeviceModel {
    # .SYNOPSIS
    # Collects compliance data for managed devices.
    #
    # .DESCRIPTION
    # Performs the single logical compliance collection pass. Each device model
    # carries fixed device data, collection status, warnings, setting values, and
    # failed policy keys for later dynamic-row construction.
    #
    # .PARAMETER ManagedDevice
    # Managed device objects returned from Graph.
    #
    # .PARAMETER MaxRetryCount
    # Maximum retry attempts after the first Graph request attempt.
    #
    # .PARAMETER InitialRetryDelaySeconds
    # Initial exponential-backoff delay in seconds.
    #
    # .PARAMETER MaximumRetryDelaySeconds
    # Maximum computed backoff delay in seconds.
    #
    # .EXAMPLE
    # Get-IntuneComplianceDeviceModel -ManagedDevice $arrDevice
    # # Returns normalized device compliance models.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Management.Automation.PSCustomObject. Device compliance models.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.1
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([pscustomobject])]
    param(
        [AllowNull()]
        [object[]]$ManagedDevice,

        [ValidateRange(0, 10)]
        [int]$MaxRetryCount = 5,

        [ValidateRange(1, 300)]
        [int]$InitialRetryDelaySeconds = 2,

        [ValidateRange(1, 3600)]
        [int]$MaximumRetryDelaySeconds = 60
    )

    foreach ($objManagedDevice in @($ManagedDevice)) {
        $strManagedDeviceId = ConvertTo-IntuneComplianceString -Value (
            Get-IntuneComplianceObjectProperty -InputObject $objManagedDevice -Name 'id'
        )
        $listWarning = [System.Collections.Generic.List[string]]::new()
        $listSetting = [System.Collections.Generic.List[pscustomobject]]::new()
        $listFailedPolicyKey = [System.Collections.Generic.List[string]]::new()
        $boolPolicyCollectionFailed = $false
        $hashtableProcessedPolicyKey = @{}

        try {
            $strPolicyUri = Resolve-IntuneComplianceGraphUri `
                -ResourcePath ('/deviceManagement/managedDevices/{0}/deviceCompliancePolicyStates' -f $strManagedDeviceId)
            $arrPolicyState = @(
                Get-IntuneComplianceGraphCollection `
                    -Uri $strPolicyUri `
                    -MaxRetryCount $MaxRetryCount `
                    -InitialRetryDelaySeconds $InitialRetryDelaySeconds `
                    -MaximumRetryDelaySeconds $MaximumRetryDelaySeconds
            )
        } catch {
            Write-Debug -Message ('Policy-state collection failed for one device: {0}' -f $_.Exception.GetType().FullName)
            Write-Warning -Message 'Compliance policy-state collection failed for one managed device; exporting a failed row.'
            $boolPolicyCollectionFailed = $true
            $listWarning.Add('PolicyStateCollectionFailed')
            $arrPolicyState = @()
        }

        foreach ($objPolicyState in $arrPolicyState) {
            $strPolicyStateId = ConvertTo-IntuneComplianceString -Value (
                Get-IntuneComplianceObjectProperty -InputObject $objPolicyState -Name 'id'
            )
            $strPolicyDisplayName = ConvertTo-IntuneComplianceString -Value (
                Get-IntuneComplianceObjectProperty -InputObject $objPolicyState -Name 'displayName'
            )
            if ([string]::IsNullOrWhiteSpace($strPolicyDisplayName)) {
                $strPolicyDisplayName = ConvertTo-IntuneComplianceString -Value (
                    Get-IntuneComplianceObjectProperty -InputObject $objPolicyState -Name 'policyDisplayName'
                )
            }

            $strPolicyKey = $strPolicyStateId
            if ([string]::IsNullOrWhiteSpace($strPolicyKey)) {
                $strPolicyKey = $strPolicyDisplayName
            }

            if (-not [string]::IsNullOrWhiteSpace($strPolicyKey)) {
                if ($hashtableProcessedPolicyKey.ContainsKey($strPolicyKey)) {
                    continue
                }

                $hashtableProcessedPolicyKey[$strPolicyKey] = $true
            }

            $objSettingState = Get-IntuneComplianceObjectProperty -InputObject $objPolicyState -Name 'settingStates'
            $arrSettingState = @()
            if ($null -ne $objSettingState) {
                $arrSettingState = @($objSettingState)
            }

            $intSettingCount = 0
            $objSettingCount = Get-IntuneComplianceObjectProperty -InputObject $objPolicyState -Name 'settingCount'
            if ($null -ne $objSettingCount) {
                $intSettingCount = [int]$objSettingCount
            }

            if (($arrSettingState.Count -eq 0) -and ($intSettingCount -gt 0)) {
                try {
                    $strSettingUri = Resolve-IntuneComplianceGraphUri `
                        -ResourcePath ('/deviceManagement/managedDevices/{0}/deviceCompliancePolicyStates/{1}/settingStates' -f $strManagedDeviceId, $strPolicyStateId)
                    $arrSettingState = @(
                        Get-IntuneComplianceGraphCollection `
                            -Uri $strSettingUri `
                            -MaxRetryCount $MaxRetryCount `
                            -InitialRetryDelaySeconds $InitialRetryDelaySeconds `
                            -MaximumRetryDelaySeconds $MaximumRetryDelaySeconds
                    )
                } catch {
                    Write-Debug -Message ('Setting-state collection failed for one policy: {0}' -f $_.Exception.GetType().FullName)
                    Write-Warning -Message 'Compliance setting-state collection failed for one managed device policy; exporting partial row data.'
                    $listWarning.Add(('SettingStateCollectionFailed:{0}' -f $strPolicyKey))
                    $listFailedPolicyKey.Add($strPolicyKey)
                    $arrSettingState = @()
                }
            }

            foreach ($objSettingStateItem in $arrSettingState) {
                $strSettingLabel = Get-IntuneComplianceSettingLabel -SettingState $objSettingStateItem
                if ([string]::IsNullOrWhiteSpace($strSettingLabel)) {
                    $listWarning.Add(('SettingLabelMissing:{0}' -f $strPolicyKey))
                    continue
                }

                $objSettingValue = Get-IntuneComplianceObjectProperty -InputObject $objSettingStateItem -Name 'state'
                $strSettingValue = 'unknown'
                if ($null -ne $objSettingValue) {
                    $strSettingValue = ConvertTo-IntuneComplianceString -Value $objSettingValue
                } else {
                    $listWarning.Add(('SettingStateMissing:{0}:{1}' -f $strPolicyKey, $strSettingLabel))
                }

                $objNormalizedSetting = [pscustomobject]@{
                    ManagedDeviceId = $strManagedDeviceId
                    PolicyStateId = $strPolicyStateId
                    PolicyDisplayName = $strPolicyDisplayName
                    PolicyState = ConvertTo-IntuneComplianceString -Value (
                        Get-IntuneComplianceObjectProperty -InputObject $objPolicyState -Name 'state'
                    )
                    PolicyVersion = ConvertTo-IntuneComplianceString -Value (
                        Get-IntuneComplianceObjectProperty -InputObject $objPolicyState -Name 'version'
                    )
                    PolicyPlatformType = ConvertTo-IntuneComplianceString -Value (
                        Get-IntuneComplianceObjectProperty -InputObject $objPolicyState -Name 'platformType'
                    )
                    SettingIdentity = ConvertTo-IntuneComplianceString -Value (
                        Get-IntuneComplianceObjectProperty -InputObject $objSettingStateItem -Name 'id'
                    )
                    SettingDisplayLabel = $strSettingLabel
                    SettingState = $strSettingValue
                    ColumnKey = ('{0}|{1}' -f $strPolicyKey, $strSettingLabel)
                    PolicyKey = $strPolicyKey
                }
                $listSetting.Add($objNormalizedSetting)
            }
        }

        $strCollectionStatus = 'Complete'
        if ($boolPolicyCollectionFailed) {
            $strCollectionStatus = 'Failed'
        } elseif (($listWarning.Count -gt 0) -or ($listFailedPolicyKey.Count -gt 0)) {
            $strCollectionStatus = 'Partial'
        }

        [pscustomobject]@{
            ManagedDevice = $objManagedDevice
            ManagedDeviceId = $strManagedDeviceId
            CollectionStatus = $strCollectionStatus
            CollectionWarnings = [string[]]$listWarning.ToArray()
            Settings = [object[]]$listSetting.ToArray()
            FailedPolicyKeys = [string[]]$listFailedPolicyKey.ToArray()
            PolicyCollectionFailed = $boolPolicyCollectionFailed
        }
    }
}

function Get-IntuneComplianceSettingLabel {
    # .SYNOPSIS
    # Resolves a compliance setting display label.
    #
    # .DESCRIPTION
    # Applies the required setting label precedence: settingName, setting, then
    # instanceDisplayName.
    #
    # .PARAMETER SettingState
    # Compliance setting-state object to inspect.
    #
    # .EXAMPLE
    # Get-IntuneComplianceSettingLabel -SettingState $objSetting
    # # Returns the display label for the setting.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.String. Setting display label or an empty string.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([string])]
    param(
        [AllowNull()]
        [object]$SettingState
    )

    foreach ($strPropertyName in @('settingName', 'setting', 'instanceDisplayName')) {
        $strValue = ConvertTo-IntuneComplianceString -Value (
            Get-IntuneComplianceObjectProperty -InputObject $SettingState -Name $strPropertyName
        )
        if (-not [string]::IsNullOrWhiteSpace($strValue)) {
            return $strValue
        }
    }

    return ''
}

function Get-IntuneComplianceDynamicColumn {
    # .SYNOPSIS
    # Discovers dynamic compliance setting columns.
    #
    # .DESCRIPTION
    # Discovers policy-qualified dynamic columns from the normalized model,
    # disambiguates duplicate headers deterministically, and returns columns in
    # deterministic sort order.
    #
    # .PARAMETER DeviceModel
    # Device compliance models collected in the single Graph pass.
    #
    # .EXAMPLE
    # Get-IntuneComplianceDynamicColumn -DeviceModel $arrModel
    # # Returns dynamic column metadata.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Management.Automation.PSCustomObject. Dynamic column metadata.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([pscustomobject])]
    param(
        [AllowNull()]
        [object[]]$DeviceModel
    )

    $hashtableColumn = @{}
    foreach ($objDeviceModel in @($DeviceModel)) {
        foreach ($objSetting in @($objDeviceModel.Settings)) {
            if (-not $hashtableColumn.ContainsKey($objSetting.ColumnKey)) {
                $strPolicyHeaderName = $objSetting.PolicyDisplayName
                if ([string]::IsNullOrWhiteSpace($strPolicyHeaderName)) {
                    $strPolicyHeaderName = $objSetting.PolicyStateId
                }

                $strHeader = 'Policy: {0} | Setting: {1}' -f $strPolicyHeaderName, $objSetting.SettingDisplayLabel
                $hashtableColumn[$objSetting.ColumnKey] = [pscustomobject]@{
                    ColumnKey = $objSetting.ColumnKey
                    Header = $strHeader
                    PolicyDisplayName = $strPolicyHeaderName
                    SettingDisplayLabel = $objSetting.SettingDisplayLabel
                    PolicyStateId = $objSetting.PolicyStateId
                    PolicyKey = $objSetting.PolicyKey
                }
            }
        }
    }

    $arrColumn = @($hashtableColumn.Values)
    $hashtableHeaderCount = @{}
    foreach ($objColumn in $arrColumn) {
        if ($hashtableHeaderCount.ContainsKey($objColumn.Header)) {
            $hashtableHeaderCount[$objColumn.Header] = [int]$hashtableHeaderCount[$objColumn.Header] + 1
        } else {
            $hashtableHeaderCount[$objColumn.Header] = 1
        }
    }

    foreach ($objColumn in $arrColumn) {
        if ([int]$hashtableHeaderCount[$objColumn.Header] -gt 1) {
            $objColumn.Header = '{0} | PolicyId: {1}' -f $objColumn.Header, $objColumn.PolicyStateId
        }
    }

    $arrColumn |
        Sort-Object -Property @(
            @{ Expression = 'PolicyDisplayName'; Descending = $false },
            @{ Expression = 'SettingDisplayLabel'; Descending = $false },
            @{ Expression = 'ColumnKey'; Descending = $false }
        )
}

function Get-IntuneComplianceReportColumnName {
    # .SYNOPSIS
    # Gets ordered report column names.
    #
    # .DESCRIPTION
    # Returns fixed report columns followed by dynamic compliance setting
    # headers.
    #
    # .PARAMETER DynamicColumn
    # Dynamic column metadata from Get-IntuneComplianceDynamicColumn.
    #
    # .EXAMPLE
    # Get-IntuneComplianceReportColumnName -DynamicColumn $arrColumn
    # # Returns ordered CSV column names.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.String. Column names.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([string])]
    param(
        [AllowNull()]
        [object[]]$DynamicColumn
    )

    $arrFixedColumn = @(
        'DeviceName',
        'UserPrincipal',
        'DeviceId',
        'OperatingSystem',
        'OsVersion',
        'ComplianceState',
        'LastSync',
        'CollectionStatus',
        'CollectionWarnings'
    )

    foreach ($strFixedColumn in $arrFixedColumn) {
        $strFixedColumn
    }

    foreach ($objDynamicColumn in @($DynamicColumn)) {
        $objDynamicColumn.Header
    }
}

function ConvertTo-IntuneComplianceReportRow {
    # .SYNOPSIS
    # Converts normalized models to CSV rows.
    #
    # .DESCRIPTION
    # Builds one ordered PSCustomObject per managed device with fixed columns
    # followed by dynamic setting columns. Missing and failed values use the
    # required implementation-owned cell values.
    #
    # .PARAMETER DeviceModel
    # Device compliance models collected in the single Graph pass.
    #
    # .PARAMETER DynamicColumn
    # Dynamic column metadata.
    #
    # .EXAMPLE
    # ConvertTo-IntuneComplianceReportRow -DeviceModel $arrModel -DynamicColumn $arrColumn
    # # Returns ordered report rows.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Management.Automation.PSCustomObject. CSV report rows.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([pscustomobject])]
    param(
        [AllowNull()]
        [object[]]$DeviceModel,

        [AllowNull()]
        [object[]]$DynamicColumn
    )

    $arrSortedDeviceModel = @(
        $DeviceModel |
            Sort-Object -Property @(
                @{ Expression = { ConvertTo-IntuneComplianceString -Value (Get-IntuneComplianceObjectProperty -InputObject $_.ManagedDevice -Name 'deviceName') }; Descending = $false },
                @{ Expression = 'ManagedDeviceId'; Descending = $false }
            )
    )

    foreach ($objDeviceModel in $arrSortedDeviceModel) {
        $hashtableSettingValue = @{}
        foreach ($objSetting in @($objDeviceModel.Settings)) {
            $hashtableSettingValue[$objSetting.ColumnKey] = $objSetting.SettingState
        }

        $hashtableFailedPolicyKey = @{}
        foreach ($strFailedPolicyKey in @($objDeviceModel.FailedPolicyKeys)) {
            $hashtableFailedPolicyKey[$strFailedPolicyKey] = $true
        }

        $orderedRow = [ordered]@{
            DeviceName = ConvertTo-IntuneComplianceString -Value (
                Get-IntuneComplianceObjectProperty -InputObject $objDeviceModel.ManagedDevice -Name 'deviceName'
            )
            UserPrincipal = ConvertTo-IntuneComplianceString -Value (
                Get-IntuneComplianceObjectProperty -InputObject $objDeviceModel.ManagedDevice -Name 'userPrincipalName'
            )
            DeviceId = ConvertTo-IntuneComplianceString -Value (
                Get-IntuneComplianceObjectProperty -InputObject $objDeviceModel.ManagedDevice -Name 'id'
            )
            OperatingSystem = ConvertTo-IntuneComplianceString -Value (
                Get-IntuneComplianceObjectProperty -InputObject $objDeviceModel.ManagedDevice -Name 'operatingSystem'
            )
            OsVersion = ConvertTo-IntuneComplianceString -Value (
                Get-IntuneComplianceObjectProperty -InputObject $objDeviceModel.ManagedDevice -Name 'osVersion'
            )
            ComplianceState = ConvertTo-IntuneComplianceString -Value (
                Get-IntuneComplianceObjectProperty -InputObject $objDeviceModel.ManagedDevice -Name 'complianceState'
            )
            LastSync = ConvertTo-IntuneComplianceString -Value (
                Get-IntuneComplianceObjectProperty -InputObject $objDeviceModel.ManagedDevice -Name 'lastSyncDateTime'
            )
            CollectionStatus = $objDeviceModel.CollectionStatus
            CollectionWarnings = (@($objDeviceModel.CollectionWarnings) -join ';')
        }

        foreach ($objDynamicColumn in @($DynamicColumn)) {
            $strCellValue = 'notReturned'
            if ($hashtableSettingValue.ContainsKey($objDynamicColumn.ColumnKey)) {
                $strCellValue = $hashtableSettingValue[$objDynamicColumn.ColumnKey]
            } elseif (($objDeviceModel.PolicyCollectionFailed) -or ($hashtableFailedPolicyKey.ContainsKey($objDynamicColumn.PolicyKey))) {
                $strCellValue = 'collectionFailed'
            }

            $orderedRow[$objDynamicColumn.Header] = $strCellValue
        }

        [pscustomobject]$orderedRow
    }
}

function Export-IntuneComplianceCsv {
    # .SYNOPSIS
    # Writes report rows to deterministic UTF-8 CSV.
    #
    # .DESCRIPTION
    # Converts report rows to CSV text and writes a UTF-8 without BOM temporary
    # file in the destination directory. The temp file is moved into place only
    # after CSV generation succeeds.
    #
    # .PARAMETER ExportPath
    # Resolved final CSV path.
    #
    # .PARAMETER ParentDirectory
    # Resolved destination parent directory.
    #
    # .PARAMETER ReportRow
    # Report rows to export.
    #
    # .PARAMETER ColumnName
    # Ordered column names for header-only exports.
    #
    # .EXAMPLE
    # Export-IntuneComplianceCsv -ExportPath $strPath -ParentDirectory $strParent -ReportRow $arrRow -ColumnName $arrColumn
    # # Writes the CSV file.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Void. The function throws on failure.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ExportPath,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ParentDirectory,

        [AllowNull()]
        [object[]]$ReportRow,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string[]]$ColumnName
    )

    $strTemporaryPath = [System.IO.Path]::Combine(
        $ParentDirectory,
        ('IntuneComplianceReport.{0}.csv.tmp' -f ([System.Guid]::NewGuid().ToString('N')))
    )
    $encodingUtf8NoBom = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList $false

    try {
        $arrCsvLine = @()
        if (($null -eq $ReportRow) -or ($ReportRow.Count -eq 0)) {
            $arrCsvLine = @(ConvertTo-IntuneComplianceCsvHeader -ColumnName $ColumnName)
        } else {
            $arrCsvLine = @($ReportRow | ConvertTo-Csv -NoTypeInformation)
        }

        [System.IO.File]::WriteAllLines($strTemporaryPath, [string[]]$arrCsvLine, $encodingUtf8NoBom)

        if (Test-Path -LiteralPath $ExportPath -PathType Leaf) {
            Remove-Item -LiteralPath $ExportPath -Force -ErrorAction Stop
        }

        Move-Item -LiteralPath $strTemporaryPath -Destination $ExportPath -Force -ErrorAction Stop
    } catch {
        Write-Debug -Message ('CSV export failed: {0}' -f $_.Exception.GetType().FullName)
        throw
    } finally {
        if (Test-Path -LiteralPath $strTemporaryPath -PathType Leaf) {
            Remove-Item -LiteralPath $strTemporaryPath -Force -ErrorAction SilentlyContinue
        }
    }
}

function ConvertTo-IntuneComplianceCsvHeader {
    # .SYNOPSIS
    # Converts column names to a CSV header line.
    #
    # .DESCRIPTION
    # Uses ConvertTo-Csv on an ordered placeholder object and returns only the
    # generated header line, preserving PowerShell CSV escaping behavior for
    # header-only exports.
    #
    # .PARAMETER ColumnName
    # Ordered column names.
    #
    # .EXAMPLE
    # ConvertTo-IntuneComplianceCsvHeader -ColumnName @('DeviceName', 'DeviceId')
    # # Returns a CSV header line.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.String. CSV header line.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string[]]$ColumnName
    )

    $orderedHeaderObject = [ordered]@{}
    foreach ($strColumnName in $ColumnName) {
        $orderedHeaderObject[$strColumnName] = ''
    }

    $arrCsvLine = @([pscustomobject]$orderedHeaderObject | ConvertTo-Csv -NoTypeInformation)
    return $arrCsvLine[0]
}

function Write-IntuneComplianceRunSummary {
    # .SYNOPSIS
    # Writes a high-level run summary.
    #
    # .DESCRIPTION
    # Emits required high-level counts through the information stream without
    # writing report rows or mixed object types to the success stream.
    #
    # .PARAMETER ManagedDeviceCount
    # Number of managed devices returned from Graph.
    #
    # .PARAMETER ExportedDeviceCount
    # Number of devices exported to CSV.
    #
    # .PARAMETER PartialDeviceCount
    # Number of partial or failed device rows.
    #
    # .PARAMETER MissingModuleCount
    # Number of missing required modules.
    #
    # .PARAMETER OutOfDateModuleCount
    # Number of out-of-date modules detected.
    #
    # .PARAMETER GraphRetryCount
    # Number of Graph retry attempts made.
    #
    # .PARAMETER ExportPath
    # Resolved output path written.
    #
    # .EXAMPLE
    # Write-IntuneComplianceRunSummary -ManagedDeviceCount 1 -ExportedDeviceCount 1 -PartialDeviceCount 0 -MissingModuleCount 0 -OutOfDateModuleCount 0 -GraphRetryCount 0 -ExportPath 'C:\Temp\report.csv'
    # # Writes a run summary.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # System.Void. The function writes information stream messages only.
    #
    # .NOTES
    # PRIVATE/INTERNAL HELPER - This function is not part of the public API
    # surface. Parameters, return shape, and positional contract may change
    # without notice.
    #
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([void])]
    param(
        [ValidateRange(0, [int]::MaxValue)]
        [int]$ManagedDeviceCount,

        [ValidateRange(0, [int]::MaxValue)]
        [int]$ExportedDeviceCount,

        [ValidateRange(0, [int]::MaxValue)]
        [int]$PartialDeviceCount,

        [ValidateRange(0, [int]::MaxValue)]
        [int]$MissingModuleCount,

        [ValidateRange(0, [int]::MaxValue)]
        [int]$OutOfDateModuleCount,

        [ValidateRange(0, [int]::MaxValue)]
        [int]$GraphRetryCount,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ExportPath
    )

    Write-Information -MessageData ('Managed devices returned: {0}' -f $ManagedDeviceCount)
    Write-Information -MessageData ('Devices exported: {0}' -f $ExportedDeviceCount)
    Write-Information -MessageData ('Devices with partial or failed compliance collection: {0}' -f $PartialDeviceCount)
    Write-Information -MessageData ('Missing required modules: {0}' -f $MissingModuleCount)
    Write-Information -MessageData ('Out-of-date required modules detected: {0}' -f $OutOfDateModuleCount)
    Write-Information -MessageData ('Microsoft Graph retry attempts: {0}' -f $GraphRetryCount)
    Write-Information -MessageData ('Output path written: {0}' -f $ExportPath)
}
