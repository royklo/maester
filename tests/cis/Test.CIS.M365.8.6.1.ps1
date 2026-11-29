function Test-MtCisTeamsReportSecurityConcerns {
    <#
    .SYNOPSIS
    Ensure users can report security concerns in Teams

    .DESCRIPTION
    Ensures users can report security concerns in Teams, and that reported Teams items go only to the organisation's
    reporting mailbox (CIS v8: ReportChatMessageEnabled False, ReportChatMessageToCustomizedAddressEnabled True and a
    reporting mailbox in ReportChatMessageAddresses). The Outlook reporting addresses are shown for information only.
    CIS Microsoft 365 Foundations Benchmark v8.0.0 (8.6.1, E5 L1)

    .EXAMPLE
    Test-MtCisTeamsReportSecurityConcerns

    Returns true if configured properly

    .LINK
    https://maester.dev/docs/commands/Test-MtCisTeamsReportSecurityConcerns
    #>
    [MaesterTest(
        Id = 'CIS.M365.8.6.1',
        Title = 'Ensure users can report security concerns in Teams',
        Product = 'teams',
        RelatedProduct = 'defender',
        Feature = 'messaging',
        Area = 'email-protection',
        ResourceType = 'Tenant',
        Severity = 'Medium',
        UserImpact = 'Low',
        ImplementationCost = 'Low',
        Mitre = 'T1566',
        Control = 'cis-m365:8.6.1',
        Service = ('Teams', 'ExchangeOnline'),
        Author = 'HenrikPiecha',
        Contributor = 'merill'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'Allow')]
    param()

    Write-Verbose 'Test-MtCisTeamsReportSecurityConcerns: Checking if users can report security concerns in Teams to internal destination'

    $MicrosoftTeamsCheck = Get-CsTeamsMessagingPolicy -Identity Global | Select-Object AllowSecurityEndUserReporting
    $MicrosoftReportPolicy = Get-ReportSubmissionPolicy | Select-Object ReportChatMessageEnabled, ReportChatMessageToCustomizedAddressEnabled, ReportChatMessageAddresses, ReportJunkAddresses, ReportNotJunkAddresses, ReportPhishAddresses

    $chatAddresses = @($MicrosoftReportPolicy.ReportChatMessageAddresses | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) })
    $checks = [ordered]@{
        'AllowSecurityEndUserReporting'                = @{ Value = $MicrosoftTeamsCheck.AllowSecurityEndUserReporting; Pass = $MicrosoftTeamsCheck.AllowSecurityEndUserReporting -ne $false }
        'ReportChatMessageEnabled'                     = @{ Value = $MicrosoftReportPolicy.ReportChatMessageEnabled; Pass = $MicrosoftReportPolicy.ReportChatMessageEnabled -ne $true }
        'ReportChatMessageToCustomizedAddressEnabled'  = @{ Value = $MicrosoftReportPolicy.ReportChatMessageToCustomizedAddressEnabled; Pass = $MicrosoftReportPolicy.ReportChatMessageToCustomizedAddressEnabled -eq $true }
        'ReportChatMessageAddresses'                   = @{ Value = $(if ($chatAddresses.Count -gt 0) { $chatAddresses -join ', ' } else { 'NULL' }); Pass = $chatAddresses.Count -gt 0 }
    }
    $return = @($checks.Values | Where-Object { -not $_.Pass }).Count -eq 0

    $passResult = '✅ Pass'
    $failResult = '❌ Fail'
    $result = "| Policy | Value | Status |`n"
    $result += "| --- | --- | --- |`n"
    foreach ($check in $checks.GetEnumerator()) {
        $result += "| $($check.Key) | $($check.Value.Value) | $(if ($check.Value.Pass) { $passResult } else { $failResult }) |`n"
    }
    # CIS v8 no longer audits the Outlook reporting addresses here; they are shown for information.
    foreach ($name in 'ReportJunkAddresses', 'ReportNotJunkAddresses', 'ReportPhishAddresses') {
        $value = @($MicrosoftReportPolicy.$name | Where-Object { $_ }) -join ', '
        $result += "| $name | $(if ($value) { $value } else { 'NULL' }) | Information |`n"
    }

    if ($return) {
        $testResultMarkdown = "Well done. Users can report security concerns in Teams, and reported items go only to the reporting mailbox.`n`n%TestResult%"
    } else {
        $testResultMarkdown = "Users cannot report security concerns in Teams, or reported Teams items are not sent only to a reporting mailbox.`n`n%TestResult%"
    }

    $testResultMarkdown = $testResultMarkdown -replace '%TestResult%', $result
    Add-MtTestResultDetail -Result $testResultMarkdown
    return $return
}
