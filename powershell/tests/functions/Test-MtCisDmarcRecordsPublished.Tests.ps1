# The check recognises a parsed record by its type name (DMARCRecord, a class inside
# ConvertFrom-MailAuthenticationRecordDmarc), so the tests use a class of the same name.
class DMARCRecord {
    [bool] $valid = $true
    [string] $policy
    [string] $policySubdomain
    [object] $percentage
    [object[]] $reportAggregate = @()
    [object[]] $reportForensic = @()
}

Describe 'CIS M365 DMARC check' {
    BeforeAll {
        Import-Module "$PSScriptRoot/../../Maester.psd1" -Force -WarningAction SilentlyContinue
        . "$PSScriptRoot/../helpers/Use-MtModuleFunction.ps1"
        Use-MtModuleFunction -Name Test-MtCisDmarcRecordsPublished

        $script:domains = @()
        $script:registrableDomains = @{}
        $script:dmarcResults = @{}

        Mock Get-MtExo -ModuleName Maester { $script:domains }
        Mock Get-MtRegistrableDomain -ModuleName Maester { $script:registrableDomains[$DomainName] }
        Mock ConvertFrom-MailAuthenticationRecordDmarc -ModuleName Maester { $script:dmarcResults[$DomainName] }
        Mock Add-MtTestResultDetail -ModuleName Maester {}
    }

    BeforeEach {
        $script:domains = @()
        $script:registrableDomains = @{}
        $script:dmarcResults = @{}
    }

    It 'fails a known noncompliant domain before skipping an unavailable lookup' {
        $script:domains = @(
            [pscustomobject]@{ DomainName = 'bad.example'; IsCoExistenceDomain = $false }
            [pscustomobject]@{ DomainName = 'unavailable.example'; IsCoExistenceDomain = $false }
        )
        $script:registrableDomains = @{
            'bad.example'         = 'bad.example'
            'unavailable.example' = 'unavailable.example'
        }
        $script:dmarcResults = @{
            'bad.example'         = 'Failure to obtain record'
            'unavailable.example' = 'DNS lookup unavailable'
        }

        Test-MtCisDmarcRecordsPublished | Should -BeFalse
        Should -Invoke Add-MtTestResultDetail -ModuleName Maester -Times 1 -Exactly -ParameterFilter {
            $Result -match '1 domain\(s\) do not have a compliant DMARC policy'
        }
        Should -Invoke Add-MtTestResultDetail -ModuleName Maester -Times 0 -Exactly -ParameterFilter {
            $SkippedBecause -eq 'NotSupported'
        }
    }

    It 'passes a domain with rua and without ruf (ruf is optional in CIS v8)' {
        $script:domains = @([pscustomobject]@{ DomainName = 'good.example'; IsCoExistenceDomain = $false })
        $script:registrableDomains = @{ 'good.example' = 'good.example' }
        $record = [DMARCRecord]::new()
        $record.policy = 'reject'
        $record.reportAggregate = @([pscustomobject]@{ mailAddress = 'dmarc@good.example' })
        $script:dmarcResults = @{ 'good.example' = $record }

        Test-MtCisDmarcRecordsPublished | Should -BeTrue
    }

    It 'fails a domain without rua' {
        $script:domains = @([pscustomobject]@{ DomainName = 'norua.example'; IsCoExistenceDomain = $false })
        $script:registrableDomains = @{ 'norua.example' = 'norua.example' }
        $record = [DMARCRecord]::new()
        $record.policy = 'quarantine'
        $record.reportForensic = @([pscustomobject]@{ mailAddress = 'forensic@norua.example' })
        $script:dmarcResults = @{ 'norua.example' = $record }

        Test-MtCisDmarcRecordsPublished | Should -BeFalse
        Should -Invoke Add-MtTestResultDetail -ModuleName Maester -Times 1 -Exactly -ParameterFilter { $Result -match 'Aggregate reports \(rua\)' }
    }

    It 'looks up the organizational domain after an invalid subdomain record and reports an invalid effective record' {
        $script:domains = @([pscustomobject]@{ DomainName = 'mail.example.com'; IsCoExistenceDomain = $false })
        $script:registrableDomains = @{ 'mail.example.com' = 'example.com' }
        $script:dmarcResults = @{
            'mail.example.com' = 'Invalid DMARC record'
            'example.com'      = 'Failure to obtain record'
        }

        Test-MtCisDmarcRecordsPublished | Should -BeFalse
        Should -Invoke ConvertFrom-MailAuthenticationRecordDmarc -ModuleName Maester -Times 1 -Exactly -ParameterFilter {
            $DomainName -eq 'example.com'
        }
        Should -Invoke Add-MtTestResultDetail -ModuleName Maester -Times 1 -Exactly -ParameterFilter {
            $Result -match 'Invalid DMARC record' -and $Result -match 'mail.example.com'
        }
    }
}
