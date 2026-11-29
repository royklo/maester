Describe 'Test-MtCisAttachmentFilterComprehensive (CIS M365 v8.0.0 2.1.11)' {
    BeforeAll {
        Import-Module "$PSScriptRoot/../../Maester.psd1" -Force -WarningAction SilentlyContinue
        . "$PSScriptRoot/../helpers/Use-MtModuleFunction.ps1"
        Use-MtModuleFunction -Name Test-MtCisAttachmentFilterComprehensive

        # The extension list as the test declares it.
        $source = Get-Content -LiteralPath "$PSScriptRoot/../../../tests/cis/Test.CIS.M365.2.1.11.ps1" -Raw
        $block = [regex]::Match($source, '\$L2Extensions = @\((?<list>[^)]*)\)').Groups['list'].Value
        $script:extensions = @([regex]::Matches($block, "'([^']+)'") | ForEach-Object { $_.Groups[1].Value })

        function Set-Policy {
            param([string[]] $FileTypes)
            $script:policies = @([pscustomobject]@{ Identity = 'Comprehensive'; Name = 'Comprehensive'; Id = 'Comprehensive'; EnableFileFilter = $true; FileTypes = $FileTypes })
        }
    }

    BeforeEach {
        $script:policies = @()
        Mock -ModuleName Maester Get-MtExo -ParameterFilter { $Request -eq 'MalwareFilterPolicy' } { $script:policies }
        Mock -ModuleName Maester Get-MtExo -ParameterFilter { $Request -eq 'MalwareFilterRule' } { @([pscustomobject]@{ Name = 'Rule'; State = 'Enabled'; MalwareFilterPolicy = 'Comprehensive' }) }
        Mock -ModuleName Maester Add-MtTestResultDetail { }
    }

    It 'uses the 187 extensions of CIS v8, including mobileconfig' {
        $script:extensions | Should -HaveCount 187
        @($script:extensions | Sort-Object -Unique) | Should -HaveCount 187
        $script:extensions | Should -Contain 'mobileconfig'
    }

    It 'passes with 18 extensions missing' {
        Set-Policy -FileTypes @($script:extensions | Select-Object -Skip 18)
        Test-MtCisAttachmentFilterComprehensive | Should -BeTrue
    }

    It 'fails with 19 extensions missing' {
        Set-Policy -FileTypes @($script:extensions | Select-Object -Skip 19)
        Test-MtCisAttachmentFilterComprehensive | Should -BeFalse
    }
}
