@{
    RootModule = 'IntuneComplianceReport.psm1'
    ModuleVersion = '1.0.20260629.0'
    GUID = 'e58efb34-d3ab-423e-b01d-1097ac03f017'
    Author = 'IntuneComplianceReport Maintainers'
    CompanyName = 'IntuneComplianceReport Maintainers'
    Copyright = '(c) 2026 IntuneComplianceReport Maintainers. All rights reserved.'
    Description = 'PowerShell module that exports Microsoft Intune device compliance reporting data to a wide CSV through Microsoft Graph.'
    PowerShellVersion = '5.1'
    CompatiblePSEditions = @('Desktop', 'Core')
    FunctionsToExport = @('Export-IntuneDeviceComplianceReport')
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()
    PrivateData = @{
        PSData = @{
            Tags = @(
                'Intune',
                'Compliance',
                'DeviceManagement',
                'MicrosoftGraph',
                'Reporting',
                'Endpoint',
                'CSV'
            )
            ProjectUri = 'https://github.com/franklesniak/IntuneComplianceReport'
            LicenseUri = 'https://github.com/franklesniak/IntuneComplianceReport/blob/main/LICENSE'
        }
    }
}
