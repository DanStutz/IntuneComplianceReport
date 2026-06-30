BeforeAll {
    $strRepositoryRoot = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $strModuleManifestPath = Join-Path -Path $strRepositoryRoot -ChildPath 'src/IntuneComplianceReport/IntuneComplianceReport.psd1'
    Import-Module -Name $strModuleManifestPath -Force

    function Get-IntuneComplianceTestGraphException {
        # .SYNOPSIS
        # Creates a synthetic Graph exception for tests.
        #
        # .DESCRIPTION
        # Builds an exception whose Data dictionary contains the status, headers,
        # and Graph identifiers consumed by the module's retry wrapper.
        #
        # .PARAMETER StatusCode
        # HTTP status code to attach to the exception.
        #
        # .PARAMETER Header
        # Optional response headers.
        #
        # .PARAMETER GraphErrorCode
        # Optional Graph error code.
        #
        # .EXAMPLE
        # Get-IntuneComplianceTestGraphException -StatusCode 429 -Header @{ 'Retry-After' = '1' }
        # # Returns a retryable synthetic exception.
        #
        # .INPUTS
        # None. This function does not accept pipeline input.
        #
        # .OUTPUTS
        # System.Exception. Synthetic Graph exception.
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
        [OutputType([System.Exception])]
        param(
            [ValidateRange(100, 599)]
            [int]$StatusCode,

            [hashtable]$Header = @{},

            [AllowNull()]
            [AllowEmptyString()]
            [string]$GraphErrorCode = ''
        )

        $exception = [System.Exception]::new(('Synthetic Graph failure {0}.' -f $StatusCode))
        $exception.Data['StatusCode'] = $StatusCode
        $exception.Data['Headers'] = $Header
        if (-not [string]::IsNullOrWhiteSpace($GraphErrorCode)) {
            $exception.Data['GraphErrorCode'] = $GraphErrorCode
        }

        return $exception
    }

    function Get-IntuneComplianceTestQueue {
        # .SYNOPSIS
        # Creates a queue of synthetic Graph outcomes.
        #
        # .DESCRIPTION
        # Builds a System.Collections.Queue containing response objects or
        # exceptions in the order the fake Graph delegate should return them.
        #
        # .PARAMETER InputObject
        # Ordered response or exception objects to enqueue.
        #
        # .EXAMPLE
        # Get-IntuneComplianceTestQueue -InputObject @($exception, $response)
        # # Returns a queue with a failure followed by success.
        #
        # .INPUTS
        # None. This function does not accept pipeline input.
        #
        # .OUTPUTS
        # System.Collections.Queue. Queue of test outcomes.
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
        [OutputType([System.Collections.Queue])]
        param(
            [AllowNull()]
            [object[]]$InputObject
        )

        $queue = [System.Collections.Queue]::new()
        foreach ($objInput in @($InputObject)) {
            [void]$queue.Enqueue($objInput)
        }

        Write-Output -InputObject $queue -NoEnumerate
    }

    function Initialize-IntuneComplianceTestHarness {
        # .SYNOPSIS
        # Installs module-scope test delegates.
        #
        # .DESCRIPTION
        # Replaces the module's Graph, authentication, import, sleep, jitter, and
        # environment delegates with deterministic fakes and stores request logs
        # in module scope for later assertions.
        #
        # .PARAMETER GraphResponseByUri
        # Hashtable keyed by request URI with response objects, exceptions, or
        # queues of response objects and exceptions.
        #
        # .EXAMPLE
        # Initialize-IntuneComplianceTestHarness -GraphResponseByUri $hashtableResponse
        # # Installs deterministic module delegates.
        #
        # .INPUTS
        # None. This function does not accept pipeline input.
        #
        # .OUTPUTS
        # System.Void. This helper mutates module-scope test state.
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
            [hashtable]$GraphResponseByUri = @{}
        )

        InModuleScope -ModuleName IntuneComplianceReport -Parameters @{
            GraphResponseByUri = $GraphResponseByUri
        } {
            $script:TestGraphResponseByUri = $GraphResponseByUri
            $script:TestGraphRequestLog = [System.Collections.Generic.List[pscustomobject]]::new()
            $script:TestSleepLog = [System.Collections.Generic.List[int]]::new()
            $script:TestImportCount = 0
            $script:TestConnectCount = 0
            $script:TestConnectParameter = @{}
            $script:IntuneComplianceReportGraphBaseUri = 'https://graph.microsoft.com/v1.0'
            $script:IntuneComplianceReportGraphRetryCount = 0

            $script:IntuneComplianceReportImportModuleCommand = {
                param(
                    [Parameter(Mandatory = $true)]
                    [ValidateNotNullOrEmpty()]
                    [string]$Name
                )

                [void]$Name
                $script:TestImportCount++
            }

            $script:IntuneComplianceReportConnectMgGraphCommand = {
                param(
                    [Parameter(Mandatory = $true)]
                    [ValidateNotNull()]
                    [hashtable]$Parameter
                )

                $script:TestConnectCount++
                $script:TestConnectParameter = $Parameter
            }

            $script:IntuneComplianceReportGetMgEnvironmentCommand = {
                param(
                    [Parameter(Mandatory = $true)]
                    [ValidateNotNullOrEmpty()]
                    [string]$Name
                )

                return [pscustomobject]@{
                    Name = $Name
                    GraphEndpoint = 'https://graph.microsoft.com'
                }
            }

            $script:IntuneComplianceReportJitterCommand = {
                param(
                    [Parameter(Mandatory = $true)]
                    [ValidateRange(0, 300)]
                    [int]$MaximumSeconds
                )

                [void]$MaximumSeconds
                return 0
            }

            $script:IntuneComplianceReportSleepCommand = {
                param(
                    [Parameter(Mandatory = $true)]
                    [ValidateRange(0, 3600)]
                    [int]$Seconds
                )

                $script:TestSleepLog.Add($Seconds)
            }

            $script:IntuneComplianceReportInvokeMgGraphRequestCommand = {
                param(
                    [Parameter(Mandatory = $true)]
                    [ValidateNotNull()]
                    [hashtable]$Parameter
                )

                $objRequestLog = [pscustomobject]@{
                    Method = [string]$Parameter.Method
                    Uri = [string]$Parameter.Uri
                }
                $script:TestGraphRequestLog.Add($objRequestLog)

                $strUri = [string]$Parameter.Uri
                if (-not $script:TestGraphResponseByUri.ContainsKey($strUri)) {
                    throw ('Unexpected Graph request URI in test harness: {0}' -f $strUri)
                }

                $objOutcome = $script:TestGraphResponseByUri[$strUri]
                if ($objOutcome -is [System.Collections.Queue]) {
                    if ($objOutcome.Count -eq 0) {
                        throw ('No queued Graph response remains for URI: {0}' -f $strUri)
                    }

                    $objOutcome = $objOutcome.Dequeue()
                }

                if ($objOutcome -is [System.Exception]) {
                    throw $objOutcome
                }

                return $objOutcome
            }
        }
    }

    function Get-IntuneComplianceTestRequestLog {
        # .SYNOPSIS
        # Reads the module-scope Graph request log.
        #
        # .DESCRIPTION
        # Retrieves the request log populated by Initialize-IntuneComplianceTestHarness.
        #
        # .EXAMPLE
        # Get-IntuneComplianceTestRequestLog
        # # Returns fake Graph request records.
        #
        # .INPUTS
        # None. This function does not accept pipeline input.
        #
        # .OUTPUTS
        # System.Object. Request log entries.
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
        param()

        InModuleScope -ModuleName IntuneComplianceReport {
            [object[]]$script:TestGraphRequestLog.ToArray()
        }
    }

    function Get-IntuneComplianceTestSleepLog {
        # .SYNOPSIS
        # Reads the module-scope sleep log.
        #
        # .DESCRIPTION
        # Retrieves retry sleep durations populated by the fake sleep delegate.
        #
        # .EXAMPLE
        # Get-IntuneComplianceTestSleepLog
        # # Returns retry sleep durations.
        #
        # .INPUTS
        # None. This function does not accept pipeline input.
        #
        # .OUTPUTS
        # System.Int32. Sleep durations.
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
        param()

        InModuleScope -ModuleName IntuneComplianceReport {
            [int[]]$script:TestSleepLog.ToArray()
        }
    }

    function Get-IntuneComplianceTestState {
        # .SYNOPSIS
        # Reads module-scope test counters.
        #
        # .DESCRIPTION
        # Returns import and authentication counters from the test harness.
        #
        # .EXAMPLE
        # Get-IntuneComplianceTestState
        # # Returns test harness state.
        #
        # .INPUTS
        # None. This function does not accept pipeline input.
        #
        # .OUTPUTS
        # System.Management.Automation.PSCustomObject. Test harness state.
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

        InModuleScope -ModuleName IntuneComplianceReport {
            [pscustomobject]@{
                ImportCount = $script:TestImportCount
                ConnectCount = $script:TestConnectCount
                ConnectParameter = $script:TestConnectParameter
            }
        }
    }

    function Get-IntuneComplianceSuccessGraphMap {
        # .SYNOPSIS
        # Creates a minimal successful Graph response map.
        #
        # .DESCRIPTION
        # Creates a Graph response map with one managed device and no compliance
        # policy states, useful for startup and path-validation tests.
        #
        # .PARAMETER DeviceId
        # Managed device identifier to include.
        #
        # .PARAMETER DeviceName
        # Managed device name to include.
        #
        # .EXAMPLE
        # Get-IntuneComplianceSuccessGraphMap -DeviceId 'device-1'
        # # Returns a successful response map.
        #
        # .INPUTS
        # None. This function does not accept pipeline input.
        #
        # .OUTPUTS
        # System.Collections.Hashtable. Graph response map.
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
        [OutputType([hashtable])]
        param(
            [ValidateNotNullOrEmpty()]
            [string]$DeviceId = 'device-1',

            [ValidateNotNullOrEmpty()]
            [string]$DeviceName = 'Device One'
        )

        $strManagedDeviceUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?$select=id,deviceName,userPrincipalName,complianceState,lastSyncDateTime,operatingSystem,osVersion'
        $strPolicyUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/{0}/deviceCompliancePolicyStates' -f $DeviceId
        return @{
            $strManagedDeviceUri = [pscustomobject]@{
                value = @(
                    [pscustomobject]@{
                        id = $DeviceId
                        deviceName = $DeviceName
                        userPrincipalName = 'user@example.com'
                        complianceState = 'compliant'
                        lastSyncDateTime = '2026-06-29T00:00:00Z'
                        operatingSystem = 'Windows'
                        osVersion = '11.0'
                    }
                )
            }
            $strPolicyUri = [pscustomobject]@{
                value = @()
            }
        }
    }
}

Describe 'IntuneComplianceReport module' {
    BeforeEach {
        Mock -ModuleName IntuneComplianceReport Get-PowerShellModuleUsingHashtable {
            param(
                [ref]$ReferenceToHashtable,
                [switch]$DoNotCheckPowerShellVersion,
                [switch]$WriteErrorOnFailure,
                [switch]$WriteWarningOnFailure
            )

            [void]$DoNotCheckPowerShellVersion
            [void]$WriteErrorOnFailure
            [void]$WriteWarningOnFailure
            $ReferenceToHashtable.Value['Microsoft.Graph.Authentication'] = @(
                [pscustomobject]@{
                    Name = 'Microsoft.Graph.Authentication'
                    Version = [version]'2.0.0'
                }
            )
            return 0
        }

        Mock -ModuleName IntuneComplianceReport Test-PowerShellModuleInstalledUsingHashtable {
            param(
                [hashtable]$HashtableOfInstalledModules,
                [hashtable]$HashtableOfCustomNotInstalledMessages,
                [switch]$ThrowErrorIfModuleNotInstalled,
                [switch]$ThrowWarningIfModuleNotInstalled,
                [ref]$ReferenceToArrayOfMissingModules
            )

            [void]$HashtableOfInstalledModules
            [void]$HashtableOfCustomNotInstalledMessages
            [void]$ThrowErrorIfModuleNotInstalled
            [void]$ThrowWarningIfModuleNotInstalled
            [void]$ReferenceToArrayOfMissingModules
            return $true
        }

        Mock -ModuleName IntuneComplianceReport Test-PowerShellModuleUpdatesAvailableUsingHashtable {
            param(
                [ref]$ReferenceToHashtableOfInstalledModules,
                [switch]$ThrowErrorIfModuleNotInstalled,
                [switch]$ThrowWarningIfModuleNotInstalled,
                [switch]$ThrowErrorIfModuleNotUpToDate,
                [switch]$ThrowWarningIfModuleNotUpToDate,
                [ref]$ReferenceToHashtableOfCustomNotInstalledMessages,
                [ref]$ReferenceToHashtableOfCustomNotUpToDateMessages,
                [ref]$ReferenceToArrayOfMissingModules,
                [ref]$ReferenceToArrayOfOutOfDateModules,
                [switch]$DoNotCheckPowerShellVersion
            )

            [void]$ReferenceToHashtableOfInstalledModules
            [void]$ThrowErrorIfModuleNotInstalled
            [void]$ThrowWarningIfModuleNotInstalled
            [void]$ThrowErrorIfModuleNotUpToDate
            [void]$ThrowWarningIfModuleNotUpToDate
            [void]$ReferenceToHashtableOfCustomNotInstalledMessages
            [void]$ReferenceToHashtableOfCustomNotUpToDateMessages
            [void]$ReferenceToArrayOfMissingModules
            [void]$ReferenceToArrayOfOutOfDateModules
            [void]$DoNotCheckPowerShellVersion
            return $true
        }
    }

    Context 'When importing the module' {
        It 'Exports exactly Export-IntuneDeviceComplianceReport' {
            # Arrange / Act
            $arrCommand = @(Get-Command -Module IntuneComplianceReport)

            # Assert
            $arrCommand | Should -HaveCount 1
            $arrCommand[0].Name | Should -Be 'Export-IntuneDeviceComplianceReport'
        }

        It 'Does not export private helper functions and can exercise them in module scope' {
            # Arrange / Act
            $objPrivateCommand = Get-Command -Name Get-IntuneComplianceDynamicColumn -Module IntuneComplianceReport -ErrorAction SilentlyContinue
            $arrColumn = InModuleScope -ModuleName IntuneComplianceReport {
                $objModel = [pscustomobject]@{
                    Settings = @(
                        [pscustomobject]@{
                            ColumnKey = 'policy-1|Password'
                            Header = ''
                            PolicyDisplayName = 'Baseline'
                            SettingDisplayLabel = 'Password'
                            PolicyStateId = 'policy-1'
                            PolicyKey = 'policy-1'
                        }
                    )
                }
                @(Get-IntuneComplianceDynamicColumn -DeviceModel @($objModel))
            }

            # Assert
            $objPrivateCommand | Should -BeNullOrEmpty
            $arrColumn | Should -HaveCount 1
            $arrColumn[0].Header | Should -Be 'Policy: Baseline | Setting: Password'
        }
    }

    Context 'When binding parameters' {
        It 'Rejects mixed authentication modes at parameter binding' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'mixed-auth.csv'

            # Act / Assert
            {
                Export-IntuneDeviceComplianceReport `
                    -ExportPath $strExportPath `
                    -UseDeviceAuthentication `
                    -ManagedIdentity
            } | Should -Throw
        }

        It 'Rejects incomplete certificate authentication at parameter binding' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'incomplete-cert.csv'

            # Act / Assert
            {
                Export-IntuneDeviceComplianceReport `
                    -ExportPath $strExportPath `
                    -TenantId 'contoso.onmicrosoft.com' `
                    -ApplicationId '00000000-0000-0000-0000-000000000000'
            } | Should -Throw
        }
    }

    Context 'When running startup checks' {
        It 'Fails a missing Microsoft.Graph.Authentication module before import, auth, update, or Graph calls' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'missing-module.csv'
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri (Get-IntuneComplianceSuccessGraphMap)

            Mock -ModuleName IntuneComplianceReport Test-PowerShellModuleInstalledUsingHashtable {
                param(
                    [hashtable]$HashtableOfInstalledModules,
                    [hashtable]$HashtableOfCustomNotInstalledMessages,
                    [switch]$ThrowErrorIfModuleNotInstalled,
                    [switch]$ThrowWarningIfModuleNotInstalled,
                    [ref]$ReferenceToArrayOfMissingModules
                )

                [void]$HashtableOfInstalledModules
                [void]$HashtableOfCustomNotInstalledMessages
                [void]$ThrowErrorIfModuleNotInstalled
                [void]$ThrowWarningIfModuleNotInstalled
                $ReferenceToArrayOfMissingModules.Value += 'Microsoft.Graph.Authentication'
                return $false
            }

            # Act / Assert
            {
                Export-IntuneDeviceComplianceReport -ExportPath $strExportPath
            } | Should -Throw -ExpectedMessage '*Microsoft.Graph.Authentication*Install-Module Microsoft.Graph.Authentication -Scope CurrentUser*'

            $objState = Get-IntuneComplianceTestState
            $arrRequestLog = @(Get-IntuneComplianceTestRequestLog)
            $objState.ImportCount | Should -Be 0
            $objState.ConnectCount | Should -Be 0
            $arrRequestLog | Should -HaveCount 0
            Should -Invoke -ModuleName IntuneComplianceReport -CommandName Test-PowerShellModuleUpdatesAvailableUsingHashtable -Times 0
        }

        It 'Warns and continues when module updates are available' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'update-warning.csv'
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri (Get-IntuneComplianceSuccessGraphMap)

            Mock -ModuleName IntuneComplianceReport Test-PowerShellModuleUpdatesAvailableUsingHashtable {
                param(
                    [ref]$ReferenceToHashtableOfInstalledModules,
                    [switch]$ThrowErrorIfModuleNotInstalled,
                    [switch]$ThrowWarningIfModuleNotInstalled,
                    [switch]$ThrowErrorIfModuleNotUpToDate,
                    [switch]$ThrowWarningIfModuleNotUpToDate,
                    [ref]$ReferenceToHashtableOfCustomNotInstalledMessages,
                    [ref]$ReferenceToHashtableOfCustomNotUpToDateMessages,
                    [ref]$ReferenceToArrayOfMissingModules,
                    [ref]$ReferenceToArrayOfOutOfDateModules,
                    [switch]$DoNotCheckPowerShellVersion
                )

                [void]$ReferenceToHashtableOfInstalledModules
                [void]$ThrowErrorIfModuleNotInstalled
                [void]$ThrowWarningIfModuleNotInstalled
                [void]$ThrowErrorIfModuleNotUpToDate
                [void]$ThrowWarningIfModuleNotUpToDate
                [void]$ReferenceToHashtableOfCustomNotInstalledMessages
                [void]$ReferenceToHashtableOfCustomNotUpToDateMessages
                [void]$ReferenceToArrayOfMissingModules
                [void]$DoNotCheckPowerShellVersion
                $ReferenceToArrayOfOutOfDateModules.Value += 'Microsoft.Graph.Authentication'
                Write-Warning -Message 'A newer version of Microsoft.Graph.Authentication is available.'
                return $false
            }

            # Act / Assert
            { Export-IntuneDeviceComplianceReport -ExportPath $strExportPath } | Should -Not -Throw
            Test-Path -LiteralPath $strExportPath -PathType Leaf | Should -BeTrue
            Should -Invoke -ModuleName IntuneComplianceReport -CommandName Test-PowerShellModuleUpdatesAvailableUsingHashtable -Times 1
        }

        It 'Skips the PowerShell Gallery update lookup when requested' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'skip-update.csv'
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri (Get-IntuneComplianceSuccessGraphMap)

            # Act / Assert
            { Export-IntuneDeviceComplianceReport -ExportPath $strExportPath -SkipModuleUpdateCheck } | Should -Not -Throw
            Should -Invoke -ModuleName IntuneComplianceReport -CommandName Test-PowerShellModuleUpdatesAvailableUsingHashtable -Times 0
        }

        It 'Fails an existing export path without Force before Graph calls' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'existing.csv'
            Set-Content -LiteralPath $strExportPath -Value 'existing' -Encoding UTF8
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri (Get-IntuneComplianceSuccessGraphMap)

            # Act / Assert
            { Export-IntuneDeviceComplianceReport -ExportPath $strExportPath } |
                Should -Throw -ExpectedMessage '*already exists*'
            @(Get-IntuneComplianceTestRequestLog) | Should -HaveCount 0
        }

        It 'Fails a missing parent directory without CreateParentDirectory before update, auth, or Graph calls' {
            # Arrange
            $strParentPath = Join-Path -Path $TestDrive -ChildPath 'missing-parent'
            $strExportPath = Join-Path -Path $strParentPath -ChildPath 'report.csv'
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri (Get-IntuneComplianceSuccessGraphMap)

            # Act / Assert
            { Export-IntuneDeviceComplianceReport -ExportPath $strExportPath } |
                Should -Throw -ExpectedMessage '*parent directory*does not exist*'

            $objState = Get-IntuneComplianceTestState
            $objState.ConnectCount | Should -Be 0
            @(Get-IntuneComplianceTestRequestLog) | Should -HaveCount 0
            Should -Invoke -ModuleName IntuneComplianceReport -CommandName Test-PowerShellModuleUpdatesAvailableUsingHashtable -Times 0
        }

        It 'Does not truncate an existing export path during the writeability probe' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'probe.csv'
            Set-Content -LiteralPath $strExportPath -Value 'keep me' -Encoding UTF8
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri (Get-IntuneComplianceSuccessGraphMap)

            Mock -ModuleName IntuneComplianceReport Test-PowerShellModuleInstalledUsingHashtable {
                param(
                    [hashtable]$HashtableOfInstalledModules,
                    [hashtable]$HashtableOfCustomNotInstalledMessages,
                    [switch]$ThrowErrorIfModuleNotInstalled,
                    [switch]$ThrowWarningIfModuleNotInstalled,
                    [ref]$ReferenceToArrayOfMissingModules
                )

                [void]$HashtableOfInstalledModules
                [void]$HashtableOfCustomNotInstalledMessages
                [void]$ThrowErrorIfModuleNotInstalled
                [void]$ThrowWarningIfModuleNotInstalled
                $ReferenceToArrayOfMissingModules.Value += 'Microsoft.Graph.Authentication'
                return $false
            }

            # Act / Assert
            { Export-IntuneDeviceComplianceReport -ExportPath $strExportPath -Force } | Should -Throw
            (Get-Content -LiteralPath $strExportPath -Raw) | Should -Match 'keep me'
        }
    }

    Context 'When requesting Microsoft Graph data' {
        It 'Requests managed devices with the expected select fields and no operating-system filter' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'managed-select.csv'
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri (Get-IntuneComplianceSuccessGraphMap)

            # Act
            Export-IntuneDeviceComplianceReport -ExportPath $strExportPath
            $arrRequestLog = @(Get-IntuneComplianceTestRequestLog)
            $strManagedDeviceUri = $arrRequestLog[0].Uri

            # Assert
            $strManagedDeviceUri | Should -Match '/deviceManagement/managedDevices\?\$select=id,deviceName,userPrincipalName,complianceState,lastSyncDateTime,operatingSystem,osVersion$'
            $strManagedDeviceUri | Should -Not -Match '\$filter'
        }

        It 'Follows @odata.nextLink exactly during paging' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'paging.csv'
            $strManagedDeviceUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?$select=id,deviceName,userPrincipalName,complianceState,lastSyncDateTime,operatingSystem,osVersion'
            $strNextLink = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?$skiptoken=opaque-token'
            $hashtableGraph = @{
                $strManagedDeviceUri = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'device-1'
                            deviceName = 'Device One'
                            userPrincipalName = 'one@example.com'
                            complianceState = 'compliant'
                            lastSyncDateTime = '2026-06-29T00:00:00Z'
                            operatingSystem = 'Windows'
                            osVersion = '11.0'
                        }
                    )
                    '@odata.nextLink' = $strNextLink
                }
                $strNextLink = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'device-2'
                            deviceName = 'Device Two'
                            userPrincipalName = 'two@example.com'
                            complianceState = 'compliant'
                            lastSyncDateTime = '2026-06-29T00:00:00Z'
                            operatingSystem = 'macOS'
                            osVersion = '15.0'
                        }
                    )
                }
                'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/device-1/deviceCompliancePolicyStates' = [pscustomobject]@{ value = @() }
                'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/device-2/deviceCompliancePolicyStates' = [pscustomobject]@{ value = @() }
            }
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri $hashtableGraph

            # Act
            Export-IntuneDeviceComplianceReport -ExportPath $strExportPath
            $arrRequestLog = @(Get-IntuneComplianceTestRequestLog)

            # Assert
            $arrRequestLog.Uri | Should -Contain $strNextLink
        }

        It 'Does not re-query compliance data during row construction' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'single-pass.csv'
            $strManagedDeviceUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?$select=id,deviceName,userPrincipalName,complianceState,lastSyncDateTime,operatingSystem,osVersion'
            $strPolicyUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/device-1/deviceCompliancePolicyStates'
            $hashtableGraph = @{
                $strManagedDeviceUri = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'device-1'
                            deviceName = 'Device One'
                            userPrincipalName = 'one@example.com'
                            complianceState = 'compliant'
                            lastSyncDateTime = '2026-06-29T00:00:00Z'
                            operatingSystem = 'Windows'
                            osVersion = '11.0'
                        }
                    )
                }
                $strPolicyUri = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'policy-1'
                            displayName = 'Baseline'
                            state = 'compliant'
                            settingCount = 1
                            settingStates = @(
                                [pscustomobject]@{
                                    id = 'setting-1'
                                    settingName = 'Password'
                                    state = 'compliant'
                                }
                            )
                        }
                    )
                }
            }
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri $hashtableGraph

            # Act
            Export-IntuneDeviceComplianceReport -ExportPath $strExportPath
            $arrRequestLog = @(Get-IntuneComplianceTestRequestLog)

            # Assert
            @($arrRequestLog | Where-Object { $_.Uri -eq $strPolicyUri }) | Should -HaveCount 1
            ($arrRequestLog.Uri -join "`n") | Should -Not -Match '/settingStates$'
        }

        It 'Does not request setting states twice when Graph returns duplicate policy-state ids' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'duplicate-policy-state.csv'
            $strManagedDeviceUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?$select=id,deviceName,userPrincipalName,complianceState,lastSyncDateTime,operatingSystem,osVersion'
            $strPolicyUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/device-1/deviceCompliancePolicyStates'
            $strSettingUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/device-1/deviceCompliancePolicyStates/policy-a/settingStates'
            $hashtableGraph = @{
                $strManagedDeviceUri = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'device-1'
                            deviceName = 'Device One'
                            userPrincipalName = 'one@example.com'
                            complianceState = 'compliant'
                            lastSyncDateTime = '2026-06-29T00:00:00Z'
                            operatingSystem = 'Windows'
                            osVersion = '11.0'
                        }
                    )
                }
                $strPolicyUri = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'policy-a'
                            displayName = 'Policy A'
                            state = 'compliant'
                            settingCount = 1
                        },
                        [pscustomobject]@{
                            id = 'policy-a'
                            displayName = 'Policy A'
                            state = 'compliant'
                            settingCount = 1
                        }
                    )
                }
                $strSettingUri = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'setting-a'
                            settingName = 'Password'
                            state = 'compliant'
                        }
                    )
                }
            }
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri $hashtableGraph

            # Act
            Export-IntuneDeviceComplianceReport -ExportPath $strExportPath
            $arrRequestLog = @(Get-IntuneComplianceTestRequestLog)
            $arrCsv = @(Import-Csv -LiteralPath $strExportPath)

            # Assert
            @($arrRequestLog | Where-Object { $_.Uri -eq $strSettingUri }) | Should -HaveCount 1
            $arrCsv | Should -HaveCount 1
            $arrCsv[0].CollectionStatus | Should -Be 'Complete'
            $arrCsv[0].'Policy: Policy A | Setting: Password' | Should -Be 'compliant'
        }
    }

    Context 'When retrying Microsoft Graph failures' {
        It 'Honors Retry-After for HTTP 429 without real sleep' {
            # Arrange
            $strUri = 'https://graph.microsoft.com/v1.0/test'
            $exception = Get-IntuneComplianceTestGraphException `
                -StatusCode 429 `
                -Header @{ 'Retry-After' = '7' }
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri @{
                $strUri = Get-IntuneComplianceTestQueue -InputObject @(
                    $exception,
                    [pscustomobject]@{ value = @() }
                )
            }

            # Act
            InModuleScope -ModuleName IntuneComplianceReport -Parameters @{ Uri = $strUri } {
                Invoke-IntuneComplianceGraphRequest -Method GET -Uri $Uri -MaxRetryCount 1
            }
            $arrSleepLog = @(Get-IntuneComplianceTestSleepLog)

            # Assert
            $arrSleepLog | Should -HaveCount 1
            $arrSleepLog[0] | Should -Be 7
        }

        It 'Uses bounded exponential backoff when Retry-After is absent' {
            # Arrange
            $strUri = 'https://graph.microsoft.com/v1.0/backoff'
            $exception = Get-IntuneComplianceTestGraphException -StatusCode 503
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri @{
                $strUri = Get-IntuneComplianceTestQueue -InputObject @(
                    $exception,
                    [pscustomobject]@{ value = @() }
                )
            }

            # Act
            InModuleScope -ModuleName IntuneComplianceReport -Parameters @{ Uri = $strUri } {
                Invoke-IntuneComplianceGraphRequest `
                    -Method GET `
                    -Uri $Uri `
                    -MaxRetryCount 1 `
                    -InitialRetryDelaySeconds 2 `
                    -MaximumRetryDelaySeconds 60
            }
            $arrSleepLog = @(Get-IntuneComplianceTestSleepLog)

            # Assert
            $arrSleepLog | Should -HaveCount 1
            $arrSleepLog[0] | Should -Be 2
        }

        It 'Does not retry permanent HTTP failures' {
            # Arrange
            $strUri = 'https://graph.microsoft.com/v1.0/permanent'
            $exception = Get-IntuneComplianceTestGraphException -StatusCode 400
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri @{
                $strUri = $exception
            }

            # Act / Assert
            {
                InModuleScope -ModuleName IntuneComplianceReport -Parameters @{ Uri = $strUri } {
                    Invoke-IntuneComplianceGraphRequest -Method GET -Uri $Uri -MaxRetryCount 5
                }
            } | Should -Throw

            @(Get-IntuneComplianceTestRequestLog) | Should -HaveCount 1
            @(Get-IntuneComplianceTestSleepLog) | Should -HaveCount 0
        }

        It 'Includes sanitized request context and request identifiers after exhausted retries' {
            # Arrange
            $strUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?secret=value'
            $hashtableHeader = @{
                'request-id' = 'request-123'
                'client-request-id' = 'client-456'
            }
            $exception = Get-IntuneComplianceTestGraphException `
                -StatusCode 503 `
                -Header $hashtableHeader `
                -GraphErrorCode 'ServiceUnavailable'
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri @{
                $strUri = Get-IntuneComplianceTestQueue -InputObject @($exception, $exception)
            }

            # Act
            $errorRecord = {
                InModuleScope -ModuleName IntuneComplianceReport -Parameters @{ Uri = $strUri } {
                    Invoke-IntuneComplianceGraphRequest -Method GET -Uri $Uri -MaxRetryCount 1
                }
            } | Should -Throw -PassThru

            # Assert
            $errorRecord.Exception.Message | Should -Match 'Method: GET'
            $errorRecord.Exception.Message | Should -Match 'Uri: /v1\.0/deviceManagement/managedDevices'
            $errorRecord.Exception.Message | Should -Not -Match 'secret=value'
            $errorRecord.Exception.Message | Should -Match 'StatusCode: 503'
            $errorRecord.Exception.Message | Should -Match 'GraphErrorCode: ServiceUnavailable'
            $errorRecord.Exception.Message | Should -Match 'GraphRequestId: request-123'
            $errorRecord.Exception.Message | Should -Match 'GraphClientRequestId: client-456'
            $errorRecord.Exception.Message | Should -Match 'Attempts: 2'
        }
    }

    Context 'When constructing report rows' {
        It 'Creates separate dynamic columns for duplicate setting labels under different policies' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'duplicate-columns.csv'
            $strManagedDeviceUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?$select=id,deviceName,userPrincipalName,complianceState,lastSyncDateTime,operatingSystem,osVersion'
            $strPolicyUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/device-1/deviceCompliancePolicyStates'
            $hashtableGraph = @{
                $strManagedDeviceUri = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'device-1'
                            deviceName = 'Device One'
                            userPrincipalName = 'one@example.com'
                            complianceState = 'compliant'
                            lastSyncDateTime = '2026-06-29T00:00:00Z'
                            operatingSystem = 'Windows'
                            osVersion = '11.0'
                        }
                    )
                }
                $strPolicyUri = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'policy-a'
                            displayName = 'Policy A'
                            settingStates = @(
                                [pscustomobject]@{
                                    id = 'setting-a'
                                    settingName = 'Password'
                                    state = 'compliant'
                                }
                            )
                        },
                        [pscustomobject]@{
                            id = 'policy-b'
                            displayName = 'Policy B'
                            settingStates = @(
                                [pscustomobject]@{
                                    id = 'setting-b'
                                    settingName = 'Password'
                                    state = 'nonCompliant'
                                }
                            )
                        }
                    )
                }
            }
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri $hashtableGraph

            # Act
            Export-IntuneDeviceComplianceReport -ExportPath $strExportPath
            $arrCsv = @(Import-Csv -LiteralPath $strExportPath)

            # Assert
            $arrCsv | Should -HaveCount 1
            $arrCsv[0].PSObject.Properties.Name | Should -Contain 'Policy: Policy A | Setting: Password'
            $arrCsv[0].PSObject.Properties.Name | Should -Contain 'Policy: Policy B | Setting: Password'
            $arrCsv[0].'Policy: Policy A | Setting: Password' | Should -Be 'compliant'
            $arrCsv[0].'Policy: Policy B | Setting: Password' | Should -Be 'nonCompliant'
        }

        It 'Uses notReturned for completed devices missing a discovered setting' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'not-returned.csv'
            $strManagedDeviceUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?$select=id,deviceName,userPrincipalName,complianceState,lastSyncDateTime,operatingSystem,osVersion'
            $hashtableGraph = @{
                $strManagedDeviceUri = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'device-1'
                            deviceName = 'Device One'
                            userPrincipalName = 'one@example.com'
                            complianceState = 'compliant'
                            lastSyncDateTime = '2026-06-29T00:00:00Z'
                            operatingSystem = 'Windows'
                            osVersion = '11.0'
                        },
                        [pscustomobject]@{
                            id = 'device-2'
                            deviceName = 'Device Two'
                            userPrincipalName = 'two@example.com'
                            complianceState = 'compliant'
                            lastSyncDateTime = '2026-06-29T00:00:00Z'
                            operatingSystem = 'Windows'
                            osVersion = '11.0'
                        }
                    )
                }
                'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/device-1/deviceCompliancePolicyStates' = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'policy-a'
                            displayName = 'Policy A'
                            settingStates = @(
                                [pscustomobject]@{
                                    id = 'setting-a'
                                    settingName = 'Password'
                                    state = 'compliant'
                                }
                            )
                        }
                    )
                }
                'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/device-2/deviceCompliancePolicyStates' = [pscustomobject]@{
                    value = @()
                }
            }
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri $hashtableGraph

            # Act
            Export-IntuneDeviceComplianceReport -ExportPath $strExportPath
            $arrCsv = @(Import-Csv -LiteralPath $strExportPath)
            $objDeviceTwo = @($arrCsv | Where-Object { $_.DeviceId -eq 'device-2' })[0]

            # Assert
            $objDeviceTwo.'Policy: Policy A | Setting: Password' | Should -Be 'notReturned'
            $objDeviceTwo.CollectionStatus | Should -Be 'Complete'
        }

        It 'Uses collectionFailed for failed per-policy setting collection and marks the row partial' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'collection-failed.csv'
            $strManagedDeviceUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?$select=id,deviceName,userPrincipalName,complianceState,lastSyncDateTime,operatingSystem,osVersion'
            $strDeviceOnePolicyUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/device-1/deviceCompliancePolicyStates'
            $strDeviceTwoPolicyUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/device-2/deviceCompliancePolicyStates'
            $strDeviceOneSettingUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/device-1/deviceCompliancePolicyStates/policy-a/settingStates'
            $strDeviceTwoSettingUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/device-2/deviceCompliancePolicyStates/policy-a/settingStates'
            $hashtableGraph = @{
                $strManagedDeviceUri = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'device-1'
                            deviceName = 'Device One'
                            userPrincipalName = 'one@example.com'
                            complianceState = 'compliant'
                            lastSyncDateTime = '2026-06-29T00:00:00Z'
                            operatingSystem = 'Windows'
                            osVersion = '11.0'
                        },
                        [pscustomobject]@{
                            id = 'device-2'
                            deviceName = 'Device Two'
                            userPrincipalName = 'two@example.com'
                            complianceState = 'compliant'
                            lastSyncDateTime = '2026-06-29T00:00:00Z'
                            operatingSystem = 'Windows'
                            osVersion = '11.0'
                        }
                    )
                }
                $strDeviceOnePolicyUri = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'policy-a'
                            displayName = 'Policy A'
                            settingCount = 1
                        }
                    )
                }
                $strDeviceTwoPolicyUri = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'policy-a'
                            displayName = 'Policy A'
                            settingCount = 1
                        }
                    )
                }
                $strDeviceOneSettingUri = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'setting-a'
                            settingName = 'Password'
                            state = 'compliant'
                        }
                    )
                }
                $strDeviceTwoSettingUri = Get-IntuneComplianceTestGraphException -StatusCode 400
            }
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri $hashtableGraph

            # Act
            Export-IntuneDeviceComplianceReport -ExportPath $strExportPath
            $arrCsv = @(Import-Csv -LiteralPath $strExportPath)
            $objDeviceTwo = @($arrCsv | Where-Object { $_.DeviceId -eq 'device-2' })[0]

            # Assert
            $objDeviceTwo.CollectionStatus | Should -Be 'Partial'
            $objDeviceTwo.CollectionWarnings | Should -Match 'SettingStateCollectionFailed:policy-a'
            $objDeviceTwo.'Policy: Policy A | Setting: Password' | Should -Be 'collectionFailed'
        }

        It 'Fails after writing the CSV when FailOnPartial is set' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'fail-on-partial.csv'
            $strManagedDeviceUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?$select=id,deviceName,userPrincipalName,complianceState,lastSyncDateTime,operatingSystem,osVersion'
            $strPolicyUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/device-1/deviceCompliancePolicyStates'
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri @{
                $strManagedDeviceUri = [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            id = 'device-1'
                            deviceName = 'Device One'
                            userPrincipalName = 'one@example.com'
                            complianceState = 'compliant'
                            lastSyncDateTime = '2026-06-29T00:00:00Z'
                            operatingSystem = 'Windows'
                            osVersion = '11.0'
                        }
                    )
                }
                $strPolicyUri = Get-IntuneComplianceTestGraphException -StatusCode 400
            }

            # Act / Assert
            { Export-IntuneDeviceComplianceReport -ExportPath $strExportPath -FailOnPartial } |
                Should -Throw -ExpectedMessage '*partial or failed collection*'
            Test-Path -LiteralPath $strExportPath -PathType Leaf | Should -BeTrue
            $arrCsv = @(Import-Csv -LiteralPath $strExportPath)
            $arrCsv[0].CollectionStatus | Should -Be 'Failed'
        }
    }

    Context 'When writing CSV output' {
        It 'Uses fixed columns in the documented order for a header-only export' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'header-only.csv'
            $strManagedDeviceUri = 'https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?$select=id,deviceName,userPrincipalName,complianceState,lastSyncDateTime,operatingSystem,osVersion'
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri @{
                $strManagedDeviceUri = [pscustomobject]@{ value = @() }
            }

            # Act
            Export-IntuneDeviceComplianceReport -ExportPath $strExportPath
            $strHeaderLine = (Get-Content -LiteralPath $strExportPath -Raw).Trim()

            # Assert
            $strHeaderLine | Should -Be '"DeviceName","UserPrincipal","DeviceId","OperatingSystem","OsVersion","ComplianceState","LastSync","CollectionStatus","CollectionWarnings"'
        }

        It 'Writes UTF-8 without BOM' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'encoding.csv'
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri (Get-IntuneComplianceSuccessGraphMap)

            # Act
            Export-IntuneDeviceComplianceReport -ExportPath $strExportPath
            $arrByte = [System.IO.File]::ReadAllBytes($strExportPath)

            # Assert
            $arrByte | Should -Not -BeNullOrEmpty
            if ($arrByte.Count -ge 3) {
                [int]$arrByte[0] | Should -Not -Be 239
                [int]$arrByte[1] | Should -Not -Be 187
                [int]$arrByte[2] | Should -Not -Be 191
            }
        }

        It 'Does not emit report rows to the success stream during normal export' {
            # Arrange
            $strExportPath = Join-Path -Path $TestDrive -ChildPath 'success-stream.csv'
            Initialize-IntuneComplianceTestHarness -GraphResponseByUri (Get-IntuneComplianceSuccessGraphMap)

            # Act
            $arrOutput = @(Export-IntuneDeviceComplianceReport -ExportPath $strExportPath)

            # Assert
            $arrOutput | Should -HaveCount 0
            Test-Path -LiteralPath $strExportPath -PathType Leaf | Should -BeTrue
        }
    }
}
