#requires -Version 5.1
# .SYNOPSIS
# Builds a staged IntuneComplianceReport module artifact.
#
# .DESCRIPTION
# Stages the source module folder into an artifact directory, validates the
# staged manifest, imports the staged module, and verifies the public command
# export contract. The build preserves the source folder layout and does not
# concatenate the module's .ps1 parts into a generated .psm1 file.
#
# .PARAMETER RepositoryRoot
# Repository root that contains src/IntuneComplianceReport. Defaults to the
# parent directory of this script's directory.
#
# .PARAMETER SourceModulePath
# Source module folder to stage. Defaults to src/IntuneComplianceReport under
# RepositoryRoot.
#
# .PARAMETER OutputRootPath
# Artifact root that will contain the IntuneComplianceReport module folder.
# Defaults to artifacts/module under RepositoryRoot.
#
# .PARAMETER Clean
# Removes an existing staged IntuneComplianceReport artifact before copying.
#
# .EXAMPLE
# .\scripts\Invoke-IntuneComplianceReportModuleBuild.ps1 -Clean
# # Builds and validates artifacts/module/IntuneComplianceReport.
#
# .INPUTS
# None. This script does not accept pipeline input.
#
# .OUTPUTS
# [pscustomobject] A build summary with staged artifact paths and exported
# function names.
#
# .NOTES
# Version: 1.0.20260629.0
# Positional parameters are not supported.
#
[CmdletBinding(PositionalBinding = $false)]
[OutputType([pscustomobject])]
param(
    [AllowNull()]
    [AllowEmptyString()]
    [string]$RepositoryRoot,

    [AllowNull()]
    [AllowEmptyString()]
    [string]$SourceModulePath,

    [AllowNull()]
    [AllowEmptyString()]
    [string]$OutputRootPath,

    [switch]$Clean
)

function Invoke-IntuneComplianceReportModuleBuild {
    # .SYNOPSIS
    # Builds a staged IntuneComplianceReport module artifact.
    #
    # .DESCRIPTION
    # Copies the source module folder to an artifact root, validates the staged
    # manifest with Test-ModuleManifest, imports the staged module, and verifies
    # that exactly Export-IntuneDeviceComplianceReport is exported.
    #
    # The build preserves the source module layout. It intentionally does not
    # assemble public and private .ps1 files into a monolithic generated .psm1.
    #
    # .PARAMETER RepositoryRoot
    # Repository root that contains src/IntuneComplianceReport. Defaults to the
    # parent directory of this script's directory.
    #
    # .PARAMETER SourceModulePath
    # Source module folder to stage. Defaults to src/IntuneComplianceReport under
    # RepositoryRoot.
    #
    # .PARAMETER OutputRootPath
    # Artifact root that will contain the IntuneComplianceReport module folder.
    # Defaults to artifacts/module under RepositoryRoot.
    #
    # .PARAMETER Clean
    # Removes an existing staged IntuneComplianceReport artifact before copying.
    #
    # .EXAMPLE
    # Invoke-IntuneComplianceReportModuleBuild -Clean
    # # Builds and validates artifacts/module/IntuneComplianceReport.
    #
    # .INPUTS
    # None. This function does not accept pipeline input.
    #
    # .OUTPUTS
    # [pscustomobject] A build summary with staged artifact paths and exported
    # function names.
    #
    # .NOTES
    # Version: 1.0.20260629.0
    # Positional parameters are not supported.
    #
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([pscustomobject])]
    param(
        [AllowNull()]
        [AllowEmptyString()]
        [string]$RepositoryRoot,

        [AllowNull()]
        [AllowEmptyString()]
        [string]$SourceModulePath,

        [AllowNull()]
        [AllowEmptyString()]
        [string]$OutputRootPath,

        [switch]$Clean
    )

    Set-StrictMode -Version Latest

    $strRepositoryRoot = $RepositoryRoot
    if ([string]::IsNullOrWhiteSpace($strRepositoryRoot)) {
        $strRepositoryRoot = Split-Path -Path $PSScriptRoot -Parent
    }

    $strResolvedRepositoryRoot = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($strRepositoryRoot)
    if (-not (Test-Path -LiteralPath $strResolvedRepositoryRoot -PathType Container)) {
        throw ('RepositoryRoot does not exist or is not a directory: {0}' -f $strResolvedRepositoryRoot)
    }

    $strSourceModulePath = $SourceModulePath
    if ([string]::IsNullOrWhiteSpace($strSourceModulePath)) {
        $strSourceModulePath = Join-Path -Path $strResolvedRepositoryRoot -ChildPath 'src/IntuneComplianceReport'
    }
    $strResolvedSourceModulePath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($strSourceModulePath)
    if (-not (Test-Path -LiteralPath $strResolvedSourceModulePath -PathType Container)) {
        throw ('SourceModulePath does not exist or is not a directory: {0}' -f $strResolvedSourceModulePath)
    }

    $strOutputRootPath = $OutputRootPath
    if ([string]::IsNullOrWhiteSpace($strOutputRootPath)) {
        $strOutputRootPath = Join-Path -Path $strResolvedRepositoryRoot -ChildPath 'artifacts/module'
    }
    $strResolvedOutputRootPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($strOutputRootPath)
    [void]([System.IO.Directory]::CreateDirectory($strResolvedOutputRootPath))

    $strOutputModulePath = Join-Path -Path $strResolvedOutputRootPath -ChildPath 'IntuneComplianceReport'
    if (Test-Path -LiteralPath $strOutputModulePath) {
        if (-not $Clean) {
            throw ('Output module artifact already exists. Re-run with -Clean to replace it: {0}' -f $strOutputModulePath)
        }

        Remove-Item -LiteralPath $strOutputModulePath -Recurse -Force -ErrorAction Stop
    }

    Copy-Item `
        -LiteralPath $strResolvedSourceModulePath `
        -Destination $strResolvedOutputRootPath `
        -Recurse `
        -Force `
        -ErrorAction Stop

    $strManifestPath = Join-Path -Path $strOutputModulePath -ChildPath 'IntuneComplianceReport.psd1'
    $objManifestInfo = Test-ModuleManifest -Path $strManifestPath -ErrorAction Stop

    $objModuleInfo = Import-Module -Name $strManifestPath -Force -PassThru -ErrorAction Stop
    $arrExportedFunction = @($objModuleInfo.ExportedFunctions.Keys | Sort-Object)
    Remove-Module -ModuleInfo $objModuleInfo -Force -ErrorAction SilentlyContinue

    $arrExpectedFunction = @('Export-IntuneDeviceComplianceReport')
    if (Compare-Object -ReferenceObject $arrExpectedFunction -DifferenceObject $arrExportedFunction) {
        throw ('Built module exported unexpected functions: {0}' -f ($arrExportedFunction -join ', '))
    }

    return [pscustomobject]@{
        SourceModulePath = $strResolvedSourceModulePath
        OutputModulePath = $strOutputModulePath
        ManifestPath = $strManifestPath
        ModuleVersion = [string]$objManifestInfo.Version
        ExportedFunctions = [string[]]$arrExportedFunction
    }
}

Invoke-IntuneComplianceReportModuleBuild `
    -RepositoryRoot $RepositoryRoot `
    -SourceModulePath $SourceModulePath `
    -OutputRootPath $OutputRootPath `
    -Clean:$Clean
