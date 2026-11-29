Describe 'Test-MtCisTeamsReportSecurityConcerns (CIS M365 v8.0.0 8.6.1)' {
    BeforeAll {
        Import-Module "$PSScriptRoot/../../Maester.psd1" -Force -WarningAction SilentlyContinue
        . "$PSScriptRoot/../helpers/Use-MtModuleFunction.ps1"
        Use-MtModuleFunction -Name Test-MtCisTeamsReportSecurityConcerns
        $script:stubs = @()
        foreach ($name in 'Get-CsTeamsMessagingPolicy', 'Get-ReportSubmissionPolicy') {
            if (-not (Get-Command $name -ErrorAction SilentlyContinue)) {
                Set-Item -Path "function:global:$name" -Value { param($Identity) }
                $script:stubs += $name
            }
        }
    }

    AfterAll {
        foreach ($name in $script:stubs) { Remove-Item -Path "function:global:$name" -ErrorAction SilentlyContinue }
    }

    BeforeEach {
        $script:teams = [pscustomobject]@{ AllowSecurityEndUserReporting = $true }
        $script:report = [pscustomobject]@{
            ReportChatMessageEnabled                    = $false
            ReportChatMessageToCustomizedAddressEnabled = $true
            ReportChatMessageAddresses                  = @('soc@contoso.com')
            ReportJunkAddresses                         = @()
            ReportNotJunkAddresses                      = @()
            ReportPhishAddresses                        = @()
        }
        Mock -ModuleName Maester Get-CsTeamsMessagingPolicy { $script:teams }
        Mock -ModuleName Maester Get-ReportSubmissionPolicy { $script:report }
        Mock -ModuleName Maester Add-MtTestResultDetail { }
    }

    It 'passes when Teams reports go only to the reporting mailbox, without Outlook reporting addresses' {
        Test-MtCisTeamsReportSecurityConcerns | Should -BeTrue
    }

    It 'fails when no reporting mailbox is set for Teams' {
        $script:report.ReportChatMessageAddresses = @()
        Test-MtCisTeamsReportSecurityConcerns | Should -BeFalse
    }

    It 'fails when reported Teams items also go to Microsoft' {
        $script:report.ReportChatMessageEnabled = $true
        Test-MtCisTeamsReportSecurityConcerns | Should -BeFalse
    }

    It 'fails when reported Teams items do not go to the reporting mailbox' {
        $script:report.ReportChatMessageToCustomizedAddressEnabled = $false
        Test-MtCisTeamsReportSecurityConcerns | Should -BeFalse
    }

    It 'fails when users cannot report security concerns in Teams' {
        $script:teams.AllowSecurityEndUserReporting = $false
        Test-MtCisTeamsReportSecurityConcerns | Should -BeFalse
    }
}
