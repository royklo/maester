function Test-MtCisEnsureUserConsentToAppsDisallowed {
    <#
    .SYNOPSIS
        Checks if user consent to applications is disallowed.

    .DESCRIPTION
        Users should not be allowed to consent to applications. Fails when any permission grant policy assigned to the
        default user role starts with ManagePermissionGrantsForSelf., which includes the Microsoft-managed default
        (microsoft-user-default-recommended). Policies for resource-specific consent (ManagePermissionGrantsForOwnedResource.)
        are not evaluated.
        CIS Microsoft 365 Foundations Benchmark v8.0.0 (5.1.5.1, L2)

    .EXAMPLE
        Test-MtCisEnsureUserConsentToAppsDisallowed

        Returns true if users are not allowed to consent to applications.

    .LINK
        https://maester.dev/docs/commands/Test-MtCisEnsureUserConsentToAppsDisallowed
    #>
    [MaesterTest(
        Id = 'CIS.M365.5.1.5.1',
        Title = 'Ensure user consent to apps accessing company data on their behalf is not allowed',
        Product = 'entra',
        Feature = 'app-consent',
        Area = 'applications',
        ResourceType = 'Tenant',
        Severity = 'High',
        UserImpact = 'Medium',
        ImplementationCost = 'Low',
        Mitre = ('T1528', 'T1566.002'),
        Control = ('cis-m365:5.1.5.1', 'nist-800-53-r5:AC-6(10)', 'nist-800-53-r5:CM-5'),
        Service = 'Graph',
        Author = 'oed-metzb',
        Contributor = 'Mynster9361'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    Write-Verbose 'Getting settings...'
    $settings = (Invoke-MtGraphRequest -RelativeUri "policies/authorizationPolicy").defaultUserRolePermissions

    Write-Verbose 'Executing checks'
    # CIS v8: no permission grant policy that lets users consent for themselves (ManagePermissionGrantsForSelf.*),
    # including microsoft-user-default-recommended ('Let Microsoft manage your consent settings'). Entries that start with
    # ManagePermissionGrantsForOwnedResource. control Teams resource-specific consent and are not evaluated.
    $assigned = @($settings.permissionGrantPoliciesAssigned | Where-Object { $_ })
    $userConsentPolicies = @($assigned | Where-Object { $_ -like 'ManagePermissionGrantsForSelf.*' })
    $testResult = $userConsentPolicies.Count -eq 0

    if ($testResult) {
        $testResultMarkdown = "Well done. Users cannot consent to applications on their own behalf.`n`n%TestResult%"
    } else {
        $testResultMarkdown = "Users can consent to applications on their own behalf.`n`n%TestResult%"
    }

    $resultMd = "| Permission grant policy assigned to users | Result |`n"
    $resultMd += "| --- | --- |`n"
    foreach ($policyId in $assigned) {
        $rowResult = if ($policyId -like 'ManagePermissionGrantsForSelf.*') { '❌ Fail' } else { 'Not evaluated (resource-specific consent)' }
        $resultMd += "| $policyId | $rowResult |`n"
    }
    if ($assigned.Count -eq 0) {
        $resultMd += "| None | ✅ Pass |`n"
    }

    $testResultMarkdown = $testResultMarkdown -replace '%TestResult%', $resultMd

    Add-MtTestResultDetail -Result $testResultMarkdown
    return $testResult
}
