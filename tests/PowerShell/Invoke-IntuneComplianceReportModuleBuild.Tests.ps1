Describe 'Invoke-IntuneComplianceReportModuleBuild.ps1' {
    It 'Stages a validated module artifact with the expected public export' {
        # Arrange
        $strRepositoryRoot = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
        $strBuildScriptPath = Join-Path -Path $strRepositoryRoot -ChildPath 'scripts/Invoke-IntuneComplianceReportModuleBuild.ps1'
        $strOutputRootPath = Join-Path -Path $TestDrive -ChildPath 'module-artifact'

        # Act
        $arrBuild = @(
            & $strBuildScriptPath `
                -RepositoryRoot $strRepositoryRoot `
                -OutputRootPath $strOutputRootPath `
                -Clean
        )

        # Assert
        $arrBuild | Should -HaveCount 1
        $objBuild = $arrBuild[0]
        Test-Path -LiteralPath $objBuild.OutputModulePath -PathType Container | Should -BeTrue
        Test-Path -LiteralPath $objBuild.ManifestPath -PathType Leaf | Should -BeTrue

        $objManifestInfo = Test-ModuleManifest -Path $objBuild.ManifestPath -ErrorAction Stop
        $objManifestInfo.RootModule | Should -Be 'IntuneComplianceReport.psm1'
        @($objBuild.ExportedFunctions) | Should -Be @('Export-IntuneDeviceComplianceReport')
        @($objManifestInfo.ExportedFunctions.Keys | Sort-Object) | Should -Be @('Export-IntuneDeviceComplianceReport')
    }

    It 'Refuses to overwrite an existing staged artifact unless Clean is specified' {
        # Arrange
        $strRepositoryRoot = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
        $strBuildScriptPath = Join-Path -Path $strRepositoryRoot -ChildPath 'scripts/Invoke-IntuneComplianceReportModuleBuild.ps1'
        $strOutputRootPath = Join-Path -Path $TestDrive -ChildPath 'clean-contract'
        & $strBuildScriptPath `
            -RepositoryRoot $strRepositoryRoot `
            -OutputRootPath $strOutputRootPath `
            -Clean

        # Act / Assert
        {
            & $strBuildScriptPath `
                -RepositoryRoot $strRepositoryRoot `
                -OutputRootPath $strOutputRootPath
        } | Should -Throw -ExpectedMessage '*Re-run with -Clean*'
    }
}
