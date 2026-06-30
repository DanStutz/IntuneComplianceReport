<!-- markdownlint-disable MD013 -->
# Specification: IntuneComplianceReport PowerShell Module

## Metadata

- **Status:** Draft
- **Owner:** Repository Maintainers
- **Last Updated:** 2026-06-30
- **Scope:** Defines the target behavior for the IntuneComplianceReport PowerShell module, whose exported command exports Microsoft Intune compliance setting status for Intune-managed devices through Microsoft Graph.
- **Related:** Source references listed in [Source References](#source-references).

## Purpose

The `IntuneComplianceReport` PowerShell module exports an Intune compliance report for Microsoft Graph managed devices. Its single public command is `Export-IntuneDeviceComplianceReport`.

The module ships in a repository named `IntuneComplianceReport` and MUST support Windows PowerShell 5.1 (Desktop edition) and PowerShell 7.4.x, 7.5.x, and 7.6.x (Core edition) on Windows, macOS, and Linux.

In this specification, "the module" refers to the `IntuneComplianceReport` package, and "the command" refers to its exported `Export-IntuneDeviceComplianceReport` function.

The report scope is all Intune managed devices. The operating system value is recorded as a report column rather than used to filter devices.

The output is a wide CSV file with one row per managed device. Fixed device columns appear first. Dynamic compliance setting columns are added after the fixed columns. Dynamic columns are policy-qualified so settings with the same friendly name under different compliance policies do not overwrite each other.

## Recommended Repository Layout

The module ships in a repository named `IntuneComplianceReport` that is based on `franklesniak/copilot-repo-template`. That template places source under `src/<project>/` and PowerShell tests under `tests/PowerShell/`, so the module SHOULD use this layout:

| Path | Purpose |
| --- | --- |
| `src/IntuneComplianceReport/IntuneComplianceReport.psd1` | Module manifest. Declares `ModuleVersion`, `GUID`, `RootModule`, `PowerShellVersion`, `CompatiblePSEditions`, the exported function, and discovery `Tags`. |
| `src/IntuneComplianceReport/IntuneComplianceReport.psm1` | Root module. Dot-sources the public and private function files and exports only the public command. |
| `src/IntuneComplianceReport/Public/Export-IntuneDeviceComplianceReport.ps1` | The single exported command. |
| `src/IntuneComplianceReport/Private/` | Internal helper functions, one per file, such as the Graph request wrapper, paging helper, normalization, module preflight, writeability probe, and sleep and jitter delegates. |
| `tests/PowerShell/IntuneComplianceReport.Tests.ps1` | Pester tests with mocked Microsoft Graph responses that import the module manifest. |

The module MUST satisfy the PowerShell implementation style contract in this specification, including PSScriptAnalyzer and Pester expectations.

## Module Structure and Manifest

The `IntuneComplianceReport.psm1` root module SHOULD dot-source one function per file from `Public/` and `Private/` and then export only the public command. The `.psm1` MAY instead define the functions inline; either way, `Export-IntuneDeviceComplianceReport` MUST be the only exported command.

The module manifest (`IntuneComplianceReport.psd1`) MUST set:

- `RootModule = 'IntuneComplianceReport.psm1'`.
- `ModuleVersion` in `Major.Minor.YYYYMMDD.Revision` format.
- A stable `GUID` generated once and never changed.
- `PowerShellVersion = '5.1'`.
- `CompatiblePSEditions = @('Desktop', 'Core')`.
- `FunctionsToExport = @('Export-IntuneDeviceComplianceReport')`, listed explicitly rather than with a wildcard.
- `CmdletsToExport = @()`, `VariablesToExport = @()`, and `AliasesToExport = @()`.
- `Author`, `CompanyName`, `Copyright`, and a `Description` that names Intune compliance reporting.
- `ProjectUri` and `LicenseUri` for the `IntuneComplianceReport` repository.
- `Tags` populated with discovery keywords such as `Intune`, `Compliance`, `DeviceManagement`, `MicrosoftGraph`, `Reporting`, `Endpoint`, and `CSV`, because the module name stays a clean noun and discovery is the manifest's job.

The manifest MUST NOT list `Microsoft.Graph.Authentication` in `RequiredModules`, because the command provides its own missing-module diagnostic before importing Microsoft Graph. The manifest MUST NOT export compatibility aliases.

Functions placed in `Private/`, or otherwise omitted from `FunctionsToExport`, are internal helpers. Their `.NOTES` MUST begin with a private-helper banner, and they MUST NOT be reachable after `Import-Module` except through the public command. As an exception, a distributable/vendored helper — a reusable function that carries its own per-function `#region License` block and has clear cross-project reuse intent rather than existing as module-specific glue — is exempt from the private-helper banner even when placed under `Private/` and omitted from `FunctionsToExport`, because its `.NOTES` documents a stable, versioned distributable contract that the banner's "may change without notice" wording would contradict. The export-visibility rule still applies to such helpers: they MUST NOT be reachable after `Import-Module` except through the public command. See the PowerShell style guide's "Private/Internal Helper Function Documentation" rule for the authoritative criteria.

## Repository Metadata

The `IntuneComplianceReport` GitHub repository SHOULD use the following description and topics. They SHOULD stay consistent with the manifest `Description` and `Tags`.

GitHub repository description (350 characters or fewer):

```text
PowerShell module that exports Microsoft Intune device compliance to a wide CSV via Microsoft Graph: one row per managed device, a policy-qualified column per compliance setting, and a collection-status column. Read-only, with throttling-aware retries and full paging. Runs on Windows PowerShell 5.1 and PowerShell 7.4-7.6.
```

GitHub repository topics (lowercase and hyphenated, applied as repository topics):

- `intune`
- `microsoft-intune`
- `microsoft-graph`
- `graph-api`
- `powershell`
- `powershell-module`
- `device-compliance`
- `compliance`
- `compliance-reporting`
- `endpoint-management`
- `unified-endpoint-management`
- `mdm`
- `reporting`
- `csv`

## PowerShell Implementation Style Contract

Because `Microsoft.Graph.Authentication` requires modern PowerShell runtimes, this module MUST use the modern advanced PowerShell style rather than legacy Windows PowerShell v1.0-compatible patterns.

The module source SHOULD remain ASCII-only. Every module file (`.ps1`, `.psm1`, and `.psd1`) MUST be saved as UTF-8 without BOM unless non-ASCII characters are intentionally required for string literals or comments. If non-ASCII content is required while Windows PowerShell 5.1 support remains required, the implementation MUST either save the affected file as UTF-8 with BOM or remove the non-ASCII content.

The exported command MUST include comment-based help, placed inside the function body immediately above its `param` block, with these sections:

- `.SYNOPSIS`
- `.DESCRIPTION`
- `.PARAMETER` entries for every public parameter.
- `.EXAMPLE` entries for the supported authentication modes.
- `.INPUTS`
- `.OUTPUTS`
- `.NOTES`, including a function version in `Major.Minor.YYYYMMDD.Revision` format.

The exported `Export-IntuneDeviceComplianceReport` function MUST declare, in this order:

1. `[CmdletBinding(DefaultParameterSetName = 'DelegatedInteractive')]`.
2. `[OutputType([void])]`, because the normal behavior writes a file and does not emit report rows to the success stream.
3. The `param` block.

Because the function ships inside the module, `Set-StrictMode -Version Latest` MUST be placed at script scope in `IntuneComplianceReport.psm1` as the first executable statement, after any `#requires` and `using` statements, rather than inside the function body.

The `.psm1` MAY include `#requires -Version 5.1`, and the manifest's `PowerShellVersion = '5.1'` enforces the minimum runtime. The module MUST NOT declare `Microsoft.Graph.Authentication` in the manifest `RequiredModules` or through `#requires -Modules`, because the command provides a custom missing-module diagnostic before importing Microsoft Graph.

Public parameters and output column names MUST use PascalCase. Internal function names MUST use approved PowerShell verbs, singular nouns, and PascalCase. Local variables MUST use descriptive type-prefixed camelCase names, such as `$strExportPath`, `$intRetryAttempt`, `$boolRetryable`, `$arrDevice`, `$hashtableHeader`, or `$objGraphResponse`.

The implementation MUST use full cmdlet names and MUST NOT use aliases. It MUST use four-space indentation, one true brace style, one space around operators, and no vertical alignment padding.

Every internal helper function MUST include full comment-based help inside the function body immediately above its `param` block. Private helper functions MUST identify themselves as private/internal helpers in `.NOTES`, except for distributable/vendored helpers (those with a per-function `#region License` block and clear cross-project reuse intent), which are exempt from the private-helper banner and instead document a stable distributable contract, as described in the `Private/` internal-helper rule above and in the PowerShell style guide.

Modern functions (the exported command and its helpers) MUST use:

- `[CmdletBinding()]`.
- A singular primary `[OutputType()]`.
- Parameter validation attributes where they enforce the contract, including `[ValidateNotNullOrEmpty()]` for string parameters that cannot be empty and `[ValidateRange()]` for retry counts and delay values.
- `try`/`catch`/`finally` for error handling.
- `Write-Verbose` for user-requested progress detail and `Write-Debug` for internal diagnostics.

The implementation MUST NOT use `trap` or global `$ErrorActionPreference` toggling for normal control flow. A temporary `$VerbosePreference` change MAY be used only to suppress a noisy nested command, and only inside a `try`/`finally` block that restores the caller's preference.

Catch blocks MUST NOT be empty. A catch block that rethrows SHOULD write useful context to `Write-Debug` and then use a bare `throw` to preserve the original error. When additional terminating-error context is required, the implementation SHOULD use `$PSCmdlet.ThrowTerminatingError()` with an `ErrorRecord` whose exception preserves the original exception as `InnerException`.

Internal helper functions that stream collections SHOULD write one object at a time to the success stream. Callers that need array semantics MUST consume streaming helper output with `@(...)` to handle zero, one, or many returned objects. The exported command MAY keep an internal normalized model in memory because dynamic CSV column discovery requires a complete view of collected compliance settings before export.

## Invocation

Import the module once per session, then call the exported command:

```powershell
Import-Module IntuneComplianceReport
```

Interactive delegated run:

```powershell
Export-IntuneDeviceComplianceReport `
    -ExportPath "C:\Temp\IntuneDeviceCompliance.csv"
```

Device code delegated run:

```powershell
Export-IntuneDeviceComplianceReport `
    -ExportPath "C:\Temp\IntuneDeviceCompliance.csv" `
    -UseDeviceAuthentication
```

Managed identity run:

```powershell
Export-IntuneDeviceComplianceReport `
    -ExportPath "C:\Temp\IntuneDeviceCompliance.csv" `
    -ManagedIdentity
```

Certificate-based app-only run:

```powershell
Export-IntuneDeviceComplianceReport `
    -ExportPath "C:\Temp\IntuneDeviceCompliance.csv" `
    -TenantId "contoso.onmicrosoft.com" `
    -ApplicationId "00000000-0000-0000-0000-000000000000" `
    -CertificateThumbprint "0123456789ABCDEF0123456789ABCDEF01234567"
```

## Parameters

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `ExportPath` | `string` | Yes | Destination path for the generated CSV file. The command MUST validate this path before making Microsoft Graph data calls. |
| `Force` | `switch` | No | Allows overwriting an existing file at `ExportPath`. Without `Force`, an existing destination file MUST cause a terminating error before Graph calls. |
| `CreateParentDirectory` | `switch` | No | Allows the command to create a missing parent directory for `ExportPath`. Without this switch, a missing parent directory MUST cause a terminating error before Graph calls. |
| `SkipModuleUpdateCheck` | `switch` | No | Skips the advisory PowerShell Gallery update check for required modules. Missing required-module checks MUST still run. |
| `FailOnPartial` | `switch` | No | Causes the command to return a failure after writing the CSV if any device row has partial or failed compliance data collection. |
| `UseDeviceAuthentication` | `switch` | No | Uses delegated device code authentication with Microsoft Graph PowerShell. |
| `ManagedIdentity` | `switch` | No | Uses managed identity authentication with Microsoft Graph PowerShell. |
| `ManagedIdentityClientId` | `string` | No | User-assigned managed identity client ID. Valid only with `ManagedIdentity`. |
| `TenantId` | `string` | Conditional | Tenant identifier for certificate-based app-only authentication. |
| `ApplicationId` | `string` | Conditional | Application client ID for certificate-based app-only authentication. |
| `CertificateThumbprint` | `string` | Conditional | Certificate thumbprint for certificate-based app-only authentication. |
| `Environment` | `string` | No | Microsoft Graph PowerShell environment name. Defaults to the Microsoft Graph PowerShell module's global cloud environment. |
| `MaxRetryCount` | `int` | No | Maximum retry attempts for retryable Microsoft Graph failures. Default SHOULD be `5`. |
| `InitialRetryDelaySeconds` | `int` | No | Initial exponential-backoff delay when Graph does not provide `Retry-After`. Default SHOULD be `2`. |
| `MaximumRetryDelaySeconds` | `int` | No | Maximum computed exponential-backoff delay when Graph does not provide `Retry-After`. Default SHOULD be `60`. |

## Dependencies

The module MUST run on Windows PowerShell 5.1 (Desktop edition) and PowerShell 7.4.x, 7.5.x, and 7.6.x (Core edition) on Windows, macOS, and Linux. The manifest MUST set `PowerShellVersion = '5.1'` and `CompatiblePSEditions = @('Desktop', 'Core')`.

The module requires the Microsoft Graph PowerShell SDK authentication module, `Microsoft.Graph.Authentication`, for:

- `Connect-MgGraph`
- `Invoke-MgGraphRequest`
- `Get-MgContext`
- `Get-MgEnvironment`

The command SHOULD use `Invoke-MgGraphRequest` for Intune REST calls and SHOULD NOT require generated Microsoft Graph Intune cmdlet modules for the report workflow.

Before importing `Microsoft.Graph.Authentication` or calling `Connect-MgGraph`, the command MUST verify that `Microsoft.Graph.Authentication` is installed. A missing required module MUST cause a terminating error that includes:

- The missing module name.
- The supported PowerShell versions.
- A copy/paste-safe installation command, such as `Install-Module Microsoft.Graph.Authentication -Scope CurrentUser`.
- A note that the full `Microsoft.Graph` module is also acceptable when it installs `Microsoft.Graph.Authentication`.

The implementation MUST perform both the module-installed preflight check and the advisory update check using these existing, well-tested public helper functions from `franklesniak/PowerShell_Resources`, copied verbatim into the module's `Private/` folder:

- [`Get-PowerShellModuleUsingHashtable`](https://github.com/franklesniak/PowerShell_Resources/blob/master/Get-PowerShellModuleUsingHashtable.ps1)
- [`Test-PowerShellModuleInstalledUsingHashtable`](https://github.com/franklesniak/PowerShell_Resources/blob/master/Test-PowerShellModuleInstalledUsingHashtable.ps1)
- [`Test-PowerShellModuleUpdatesAvailableUsingHashtable`](https://github.com/franklesniak/PowerShell_Resources/blob/master/Test-PowerShellModuleUpdatesAvailableUsingHashtable.ps1)

The implementation MUST NOT reinvent, rewrite, or replace this logic with hand-rolled `Get-Module`, `Get-InstalledModule`, or `Find-Module` code. These functions already handle the cross-version and edge-case behavior and are maintained upstream, so reusing them verbatim is a maintainability requirement rather than a convenience.

These helpers accept a hashtable of module names. The implementation MUST use them to check for `Microsoft.Graph.Authentication` while treating the full `Microsoft.Graph` module, or any other package that provides `Microsoft.Graph.Authentication`, as a satisfying alternative.

The copied functions MUST preserve their original license notices, and their logic MUST NOT be altered. They MUST remain compatible with Windows PowerShell 5.1 and PowerShell 7.4.x, 7.5.x, and 7.6.x.

Unless `SkipModuleUpdateCheck` is set, the command SHOULD check whether a newer `Microsoft.Graph.Authentication` module version is available from the configured PowerShell repository after confirming that the module is installed. If an update is available, the command MUST write a warning and continue. The warning SHOULD include the installed version, available version when known, and a copy/paste-safe update command.

Module update checks are advisory. If the update check cannot reach the repository, `Find-Module` is unavailable, or the repository query fails, the command SHOULD write a warning or verbose diagnostic and continue with the installed module.

The command MUST NOT automatically install or update PowerShell modules.

The tenant MUST have an active Intune license for the Microsoft Graph Intune APIs.

The implementation SHOULD document the tested Microsoft Graph PowerShell SDK version once the module is implemented and validated.

## Startup Validation Order

The command MUST complete startup checks in this order:

1. Validate parameter combinations and retry parameter ranges.
2. Resolve `ExportPath`, validate the parent directory behavior, and verify output writeability.
3. Verify that required PowerShell modules are installed.
4. Run advisory module update checks unless `SkipModuleUpdateCheck` is set.
5. Import `Microsoft.Graph.Authentication`.
6. Authenticate to Microsoft Graph.
7. Make Microsoft Graph data requests.

Output path validation MUST run before module update checks, authentication, or Microsoft Graph data calls so an invalid export destination fails before any network-dependent work.

## Microsoft Graph Permissions

The command requires these Microsoft Graph permissions:

| Permission | Delegated | Application | Purpose |
| --- | --- | --- | --- |
| `DeviceManagementManagedDevices.Read.All` | Yes | Yes | Read Intune managed device records. |
| `DeviceManagementConfiguration.Read.All` | Yes | Yes | Read compliance policy state and compliance setting state data. |

The command MUST NOT request write permissions for the report workflow.

## Authentication Behavior

The command MUST support these authentication modes:

1. Delegated interactive authentication using `Connect-MgGraph -Scopes`.
2. Delegated device code authentication using `Connect-MgGraph -Scopes -UseDeviceAuthentication`.
3. Managed identity authentication using `Connect-MgGraph -Identity`.
4. Certificate-based app-only authentication using `Connect-MgGraph -TenantId -ClientId -CertificateThumbprint`.

Delegated runs SHOULD use `Connect-MgGraph -ContextScope Process -NoWelcome` so the command does not rely on or persist a user token cache.

The command MUST NOT accept or store client secrets. It MUST NOT print access tokens, refresh tokens, certificate private material, or secret-like values.

If the caller selects an unsupported or incomplete authentication parameter combination, the command MUST fail before making Graph requests.

## Parameter Set Contract

The command SHOULD use PowerShell parameter sets to enforce authentication-mode exclusivity at parameter-binding time.

The parameter sets SHOULD be:

| Parameter Set | Required Parameters | Optional Parameters | Forbidden Parameters |
| --- | --- | --- | --- |
| `DelegatedInteractive` | `ExportPath` | `Force`, `CreateParentDirectory`, `SkipModuleUpdateCheck`, `FailOnPartial`, `Environment`, retry parameters | `UseDeviceAuthentication`, `ManagedIdentity`, `ManagedIdentityClientId`, `TenantId`, `ApplicationId`, `CertificateThumbprint` |
| `DelegatedDeviceCode` | `ExportPath`, `UseDeviceAuthentication` | `Force`, `CreateParentDirectory`, `SkipModuleUpdateCheck`, `FailOnPartial`, `Environment`, retry parameters | `ManagedIdentity`, `ManagedIdentityClientId`, `TenantId`, `ApplicationId`, `CertificateThumbprint` |
| `ManagedIdentity` | `ExportPath`, `ManagedIdentity` | `ManagedIdentityClientId`, `Force`, `CreateParentDirectory`, `SkipModuleUpdateCheck`, `FailOnPartial`, `Environment`, retry parameters | `UseDeviceAuthentication`, `TenantId`, `ApplicationId`, `CertificateThumbprint` |
| `ApplicationCertificate` | `ExportPath`, `TenantId`, `ApplicationId`, `CertificateThumbprint` | `Force`, `CreateParentDirectory`, `SkipModuleUpdateCheck`, `FailOnPartial`, `Environment`, retry parameters | `UseDeviceAuthentication`, `ManagedIdentity`, `ManagedIdentityClientId` |

`ExportPath`, `TenantId`, `ApplicationId`, `CertificateThumbprint`, `Environment`, and `ManagedIdentityClientId` MUST use `[ValidateNotNullOrEmpty()]` when present.

`MaxRetryCount` MUST use a validation range. The valid range SHOULD be `0` through `10`, where `0` means "make one attempt and do not retry."

`InitialRetryDelaySeconds` and `MaximumRetryDelaySeconds` MUST use validation ranges. The valid ranges SHOULD be `1` through `300` seconds for the initial delay and `1` through `3600` seconds for the maximum delay. The command MUST fail at parameter binding or startup validation if `MaximumRetryDelaySeconds` is less than `InitialRetryDelaySeconds`.

## Microsoft Graph API Version

The command MUST use Microsoft Graph `v1.0` endpoints.

The command MUST centralize Graph URI construction so API version and Graph base URI do not drift across requests.

When `Environment` is specified, the command MUST pass it to `Connect-MgGraph` and MUST construct absolute Graph request URIs from the selected Microsoft Graph PowerShell environment. The command MAY use relative resource URLs only when `Invoke-MgGraphRequest` resolves them correctly for the selected environment.

## Managed Device Query Behavior

The command MUST query all Intune managed devices.

The managed-device request SHOULD use `$select` to retrieve only fields required by the report:

```text
id,deviceName,userPrincipalName,complianceState,lastSyncDateTime,operatingSystem,osVersion
```

The default managed-device endpoint is:

```text
GET /deviceManagement/managedDevices?$select=id,deviceName,userPrincipalName,complianceState,lastSyncDateTime,operatingSystem,osVersion
```

If the managed-device query fails after retry handling, the command MUST throw a terminating error and MUST NOT create or replace the CSV.

If no managed devices are returned, the command MUST write a warning or information message and export a valid CSV with the fixed columns and no data rows, unless `ExportPath` validation fails.

## Graph Request Retry Behavior

All Microsoft Graph requests MUST go through a shared request wrapper.

The wrapper MUST call `Invoke-MgGraphRequest` with `-ErrorAction Stop` and MUST be the only place where Graph request retry decisions are made.

The wrapper MUST retry:

- HTTP `429` responses.
- HTTP `500`, `502`, `503`, and `504` responses.
- Transient network or timeout exceptions that occur before a response is received.

The wrapper SHOULD retry HTTP `408` responses. It MAY retry HTTP `409` or `509` responses only when the Graph error code or response metadata indicates a transient condition and the request is safe to repeat.

The wrapper MUST NOT retry permanent request, authentication, authorization, or not-found failures, including HTTP `400`, `401`, `403`, `404`, `405`, `406`, `410`, `412`, `413`, `415`, and `422`. These failures MUST be surfaced immediately with sanitized context.

For HTTP `429` and any retryable response that includes `Retry-After`, the wrapper MUST honor the `Retry-After` response header when present. The implementation MUST support integer second values and SHOULD support HTTP-date values.

When no valid `Retry-After` value is available, the wrapper MUST use bounded exponential backoff based on `InitialRetryDelaySeconds` and capped by `MaximumRetryDelaySeconds`. The default delay calculation SHOULD be:

```text
delaySeconds = min(MaximumRetryDelaySeconds, InitialRetryDelaySeconds * 2 ^ retryAttemptIndex)
```

`retryAttemptIndex` is zero-based for the first retry after the initial failed attempt.

The implementation SHOULD add small jitter so repeated runs do not retry in lockstep. Any jitter and sleeping behavior MUST be isolated behind helper functions or injectable script-scope delegates so Pester tests can verify retry behavior without waiting for real time to pass.

`MaxRetryCount` is the maximum number of retries after the first attempt. Total attempts MUST NOT exceed `MaxRetryCount + 1`.

Before each retry, the wrapper SHOULD write a verbose message that includes the retry attempt number, sanitized request path, status code or exception type, and planned delay. It MUST NOT include authorization headers, bearer tokens, full query strings containing sensitive values, or raw response bodies.

When retry attempts are exhausted, the wrapper MUST return or throw an error that includes:

- HTTP method.
- Request URI path or sanitized absolute URI.
- Final status code when available.
- Graph error code when available.
- Graph request ID when available.
- Graph client request ID when available.
- Number of attempts.

The wrapper SHOULD extract request identifiers from response headers and from Graph error bodies such as `error.innerError.request-id` when available.

The wrapper MUST NOT log bearer tokens or authorization headers.

## Graph Collection Paging Behavior

All Microsoft Graph collection responses MUST be retrieved through a shared paging helper.

The paging helper MUST:

1. Request the initial URI through the retry wrapper.
2. Append returned `value` items to an ordered collection.
3. Detect `@odata.nextLink`.
4. Request the full `@odata.nextLink` URL as returned by Graph.
5. Continue until `@odata.nextLink` is absent.

The helper MUST NOT extract `$skip`, `$skiptoken`, or other paging-token values from the next-link URL to build a different request.

The helper MUST preserve item order within each returned page.

## Compliance Data Collection

The command MUST collect compliance policy and setting-state data in a single logical pass.

For each managed device, the command MUST request compliance policy states from:

```text
GET /deviceManagement/managedDevices/{managedDeviceId}/deviceCompliancePolicyStates
```

Within a single managed device, if Graph returns multiple compliance policy-state
objects with the same resolved policy key, the command MUST process only the
first returned object and skip later duplicates before setting-state retrieval.
The resolved policy key is the policy-state `id` when present, otherwise the
policy display name. This de-duplication MUST NOT collapse policy states across
different managed devices.

For each compliance policy state:

1. If the policy state object includes a non-empty `settingStates` collection, the command SHOULD use that collection.
2. If `settingStates` is absent or empty and the policy state's `settingCount` is greater than `0`, the command SHOULD request setting states from:

   ```text
   GET /deviceManagement/managedDevices/{managedDeviceId}/deviceCompliancePolicyStates/{policyStateId}/settingStates
   ```

3. If setting-state retrieval fails for a policy after retry handling, the command MUST mark the affected device row as partial and continue to the next policy or device.

The command MUST normalize retrieved data into an internal model before building CSV headers or rows. The model SHOULD include:

- Managed device ID.
- Device fixed properties.
- Collection status.
- Collection warnings.
- Policy state ID.
- Policy display name.
- Policy state.
- Policy version.
- Policy platform type.
- Setting identity.
- Setting display label.
- Setting state.

The command MUST NOT make a second full set of Graph calls only to populate rows after discovering columns.

## Dynamic Column Discovery

Dynamic setting columns MUST be discovered from the normalized compliance model after collection.

For each setting state, the setting display label MUST use this precedence:

1. `settingName`
2. `setting`
3. `instanceDisplayName`

If none of those values is present, the command SHOULD skip that setting state and record a collection warning for the affected device and policy.

Dynamic columns MUST be policy-qualified. The display header SHOULD use this format:

```text
Policy: <policy display name> | Setting: <setting display label>
```

If the policy display name is missing, use `Policy: <policy state ID>`.

If two dynamic columns would produce the same display header, the command MUST add a deterministic disambiguator, such as a short stable hash or the policy state ID.

Dynamic columns MUST be sorted deterministically after the fixed columns. Sort order SHOULD be:

1. Policy display name.
2. Setting display label.
3. Internal column key.

## Report Row Construction

Each output row MUST represent one Intune managed device.

Rows MUST include these fixed columns, in this order:

| Column | Source | Description |
| --- | --- | --- |
| `DeviceName` | `managedDevice.deviceName` | Intune managed device display name. |
| `UserPrincipal` | `managedDevice.userPrincipalName` | Device user principal name reported by Intune. |
| `DeviceId` | `managedDevice.id` | Intune managed device identifier. |
| `OperatingSystem` | `managedDevice.operatingSystem` | Operating system value returned by Intune. |
| `OsVersion` | `managedDevice.osVersion` | Operating system version returned by Intune. |
| `ComplianceState` | `managedDevice.complianceState` | Overall device compliance state. |
| `LastSync` | `managedDevice.lastSyncDateTime` | Last Intune device sync timestamp. |
| `CollectionStatus` | Internal | `Complete`, `Partial`, or `Failed`. |
| `CollectionWarnings` | Internal | Semicolon-separated warning codes or messages for the row. Empty when `CollectionStatus` is `Complete`. |

After fixed columns, the command MUST add one dynamic column for each discovered policy-qualified compliance setting.

For each dynamic setting column in each row:

- If the device has a matching setting state with a `state` value, the cell MUST contain that Graph state value exactly as returned.
- If the device collection completed and the setting was not returned for that device, the cell MUST contain `notReturned`.
- If policy or setting-state collection failed for the device in a way that prevents knowing the value, the cell MUST contain `collectionFailed`.
- If a setting state is returned without a `state` value, the cell SHOULD contain `unknown` and the row SHOULD include a collection warning.

Rows SHOULD be sorted by `DeviceName`, then `DeviceId`, before export.

## CSV Output

The command MUST export a UTF-8 CSV without PowerShell type information. The output SHOULD be UTF-8 without BOM for deterministic cross-version behavior.

The command MUST validate `ExportPath` before making Microsoft Graph data calls:

- If the parent directory is missing and `CreateParentDirectory` is not set, the command MUST throw a terminating error.
- If the parent directory is missing and `CreateParentDirectory` is set, the command MUST create it.
- If the destination file exists and `Force` is not set, the command MUST throw a terminating error.
- The command MUST verify that it can create or replace a file in the destination directory before Graph data collection begins.

The command MUST resolve `ExportPath` to an absolute FileSystem provider path before using .NET file APIs. Non-FileSystem provider paths MUST cause a terminating error before module checks, authentication, or Graph data requests.

The command MUST use `-LiteralPath` for concrete variable-derived paths when calling cmdlets that support it. Destructive or replacement operations such as `Move-Item` and `Remove-Item` MUST use `-LiteralPath`.

If `CreateParentDirectory` is set, the command SHOULD create the parent directory with `[System.IO.Directory]::CreateDirectory()` after resolving the parent directory to an absolute FileSystem path. If `New-Item` is used instead, the implementation MUST account for its lack of `-LiteralPath` support and MUST reject or safely handle wildcard characters in the parent path.

The writeability probe MUST use a unique temporary filename in the destination directory. It MUST NOT create, truncate, or overwrite the real `ExportPath` as a probe. The implementation MAY include or adapt the public `Test-FileWriteability` helper function for this check. If that helper is vendored into the module, the implementation MUST preserve its license notice and MUST keep the behavior compatible with Windows PowerShell 5.1 and supported PowerShell 7.x releases.

The command SHOULD write the CSV to a unique temporary file in the destination directory and move it into place only after export succeeds.

To keep encoding deterministic across Windows PowerShell 5.1 and PowerShell 7.x, the implementation SHOULD generate CSV text with `ConvertTo-Csv -NoTypeInformation` and write it with `[System.IO.File]` using a `System.Text.UTF8Encoding` instance. If the implementation uses `Export-Csv`, it MUST specify an explicit encoding and MUST have Pester coverage for the exact BOM convention on Windows PowerShell 5.1 and PowerShell 7.x.

If export fails, the command MUST throw a terminating error and MUST NOT leave a partial final CSV at `ExportPath`.

## Progress and Logging

The command SHOULD use:

- `Write-Verbose` for progress details.
- `Write-Debug` for internal diagnostics, including caught exception context before rethrowing.
- `Write-Information` for high-level run messages when appropriate.
- `Write-Warning` for recoverable per-device or per-policy collection failures.
- Terminating errors for authentication, initial device query, invalid output path, exhausted retry on required startup calls, or export failure.

The command MUST NOT use `Write-Host`.

Verbose and debug messages MUST NOT emit raw personally identifiable information, access tokens, authorization headers, certificate private material, or secret-like values. Progress diagnostics SHOULD use counts, sanitized request paths, status codes, exception types, and boolean presence indicators instead of raw user principal names or full device identifiers.

Hot-path verbose or debug messages inside per-device or per-setting loops SHOULD guard string formatting behind the corresponding preference check to avoid unnecessary allocation when the stream is disabled.

The command MUST summarize:

- Number of managed devices returned.
- Number of devices exported.
- Number of devices with partial or failed compliance collection.
- Number of missing required modules.
- Number of out-of-date required modules detected, when update checks ran successfully.
- Number of Graph retry attempts.
- Output path written.

The command MUST NOT log authorization headers, bearer tokens, client secrets, or certificate private material.

## Error Handling

Fatal errors MUST stop the command before replacing the final CSV unless the fatal condition occurs after a successful CSV export and is caused by `FailOnPartial`.

Fatal errors include:

- Invalid parameter combination.
- Invalid retry parameter range.
- Invalid or non-writable export path.
- Missing required PowerShell module.
- Failure importing `Microsoft.Graph.Authentication` after the module preflight succeeds.
- Authentication failure.
- Missing required Graph permissions after retries.
- Permanent Graph request failure for required startup or managed-device calls.
- Managed-device query failure after retries.
- CSV export failure.

Advisory module update-check failures MUST NOT be fatal unless they also reveal that a required module is missing.

Recoverable collection errors include per-device policy-state failures and per-policy setting-state failures after retries. By default, recoverable collection errors MUST produce partial rows and warnings.

When `FailOnPartial` is set and any row has `CollectionStatus` of `Partial` or `Failed`, the command MUST write the CSV and then throw a terminating error summarizing the partial collection.

## Non-Goals

The first implementation does not need to:

- Use Microsoft Graph beta endpoints.
- Store or accept client secrets.
- Require live Intune tenant integration tests in CI.
- Produce a long-form device-policy-setting CSV.
- Produce a separate run-summary file.
- Add optional device-property filters beyond the default all-managed-device scope.
- Export more than one public command; a separate `Get-IntuneDeviceComplianceReport` that returns objects to the pipeline is a possible later addition.

## Acceptance Criteria

A successful complete run MUST:

- Use the modern advanced PowerShell structure defined in this specification.
- Import on Windows PowerShell 5.1 and PowerShell 7.4.x, 7.5.x, and 7.6.x, exposing exactly one public command, `Export-IntuneDeviceComplianceReport`.
- Validate `ExportPath` before module update checks, authentication, or Graph data calls.
- Verify `Microsoft.Graph.Authentication` is installed before importing it.
- Perform the installed-module and update checks with the `franklesniak/PowerShell_Resources` helper functions copied verbatim, not with hand-rolled `Get-Module`, `Get-InstalledModule`, or `Find-Module` code.
- Warn and continue when a newer `Microsoft.Graph.Authentication` module is available unless `SkipModuleUpdateCheck` is set.
- Authenticate to Microsoft Graph with the selected supported authentication mode.
- Use read-only Microsoft Graph permissions.
- Query all Intune managed devices.
- Retrieve all pages of managed-device and compliance collection data.
- Retry throttled and transient Graph failures according to the retry contract.
- Collect compliance data without a duplicate second full Graph pass.
- Avoid duplicate per-policy setting-state requests when Graph returns duplicate
  policy-state rows for a single managed device.
- Discover policy-qualified dynamic setting columns.
- Export one row per managed device.
- Include all fixed columns in the documented order.
- Include dynamic columns in deterministic order.
- Preserve returned Graph setting `state` values.
- Use `notReturned` and `collectionFailed` only for implementation-owned collection conditions.
- Write the final CSV to `ExportPath`.
- Avoid writing report rows or mixed object types to the success stream during normal file-export runs.

A successful partial run without `FailOnPartial` MUST:

- Export a CSV.
- Mark affected rows as `Partial` or `Failed`.
- Include warning context in `CollectionWarnings`.
- Write a warning summary.

A partial run with `FailOnPartial` MUST:

- Export a CSV when export itself succeeds.
- Throw a terminating error after export.
- Surface the terminating error to the caller, and produce a non-zero exit code when the command is invoked through a script entry point such as `pwsh -Command`.

Validation MUST include Pester tests with mocked Microsoft Graph responses for:

- The module manifest imports cleanly and exports exactly `Export-IntuneDeviceComplianceReport`.
- Private helper functions are not exported and are exercised through the public command or `InModuleScope`.
- The command's parameter sets reject unsupported authentication parameter combinations.
- Missing `Microsoft.Graph.Authentication` fails before import, authentication, or Graph data calls.
- Available module updates write a warning and do not block the run.
- `SkipModuleUpdateCheck` skips the PowerShell Gallery update lookup.
- Managed-device request uses the expected `$select` fields and applies no operating-system filter.
- Pagination follows `@odata.nextLink`.
- Retry honors `Retry-After` for HTTP 429.
- Retry uses bounded exponential backoff when no `Retry-After` is present.
- Retry does not wait in real time during tests because sleep behavior is mocked or injected.
- Permanent Graph failures such as HTTP `400`, `401`, `403`, and `404` are not retried.
- Exhausted retry errors include sanitized request context and request identifiers when available.
- Single-pass collection does not re-query the same device's compliance data for row construction.
- Duplicate policy-state IDs for a single managed device do not cause duplicate
  per-policy setting-state requests.
- Duplicate setting labels under different policies produce separate dynamic columns.
- Missing settings use `notReturned`.
- Failed per-policy setting collection uses `collectionFailed` and marks the row partial.
- Existing `ExportPath` without `Force` fails before Graph calls.
- Missing parent directory without `CreateParentDirectory` fails before module update checks, authentication, or Graph data calls.
- Output writeability probe uses a unique temporary file and does not truncate an existing `ExportPath`.
- CSV export uses explicit deterministic UTF-8 encoding.
- `FailOnPartial` fails after writing a partial CSV.

Pester tests MUST use Pester 5.x syntax. Tests SHOULD follow Arrange-Act-Assert structure. Tests that assert successful execution MUST use `{ ... } | Should -Not -Throw`. Tests that inspect returned collections MUST assert non-emptiness or expected count before iteration or indexing. Tests that verify `[pscustomobject]` property names MUST use order-insensitive property-name comparisons unless the test is explicitly verifying CSV column order. Test files MUST import the module manifest in `BeforeAll` using the `Split-Path` plus `Join-Path` two-step pattern, and MUST exercise private helper functions through `InModuleScope` rather than by dot-sourcing.

## Source References

- [Microsoft Graph managedDevice resource type](https://learn.microsoft.com/en-us/graph/api/resources/intune-devices-manageddevice?view=graph-rest-1.0)
- [Microsoft Graph list managedDevices](https://learn.microsoft.com/en-us/graph/api/intune-devices-manageddevice-list?view=graph-rest-1.0)
- [Microsoft Graph deviceCompliancePolicySettingState resource type](https://learn.microsoft.com/en-us/graph/api/resources/intune-deviceconfig-devicecompliancepolicysettingstate?view=graph-rest-1.0)
- [Microsoft Graph paging guidance](https://learn.microsoft.com/en-us/graph/paging)
- [Microsoft Graph throttling guidance](https://learn.microsoft.com/en-us/graph/throttling)
- [Microsoft Graph error responses](https://learn.microsoft.com/en-us/graph/errors)
- [Microsoft Graph JSON batching guidance](https://learn.microsoft.com/en-us/graph/json-batching)
- [Microsoft Graph query parameters guidance](https://learn.microsoft.com/en-us/graph/query-parameters)
- [Microsoft Graph PowerShell authentication commands](https://learn.microsoft.com/en-us/powershell/microsoftgraph/authentication-commands?view=graph-powershell-1.0)
- [Connect-MgGraph reference](https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.authentication/connect-mggraph?view=graph-powershell-1.0)
- [Invoke-MgGraphRequest reference](https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.authentication/invoke-mggraphrequest?view=graph-powershell-1.0)
- [Get-PowerShellModuleUsingHashtable helper](https://github.com/franklesniak/PowerShell_Resources/blob/master/Get-PowerShellModuleUsingHashtable.ps1)
- [Test-PowerShellModuleInstalledUsingHashtable helper](https://github.com/franklesniak/PowerShell_Resources/blob/master/Test-PowerShellModuleInstalledUsingHashtable.ps1)
- [Test-PowerShellModuleUpdatesAvailableUsingHashtable helper](https://github.com/franklesniak/PowerShell_Resources/blob/master/Test-PowerShellModuleUpdatesAvailableUsingHashtable.ps1)
- [Test-FileWriteability helper](https://github.com/franklesniak/PowerShell_Resources/blob/master/Test-FileWriteability.ps1)
