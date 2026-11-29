Describe 'Test-MtCisEnsureUserConsentToAppsDisallowed (CIS M365 v8.0.0 5.1.5.1)' {
    BeforeAll {
        Import-Module "$PSScriptRoot/../../Maester.psd1" -Force -WarningAction SilentlyContinue
        . "$PSScriptRoot/../helpers/Use-MtModuleFunction.ps1"
        Use-MtModuleFunction -Name Test-MtCisEnsureUserConsentToAppsDisallowed
    }

    BeforeEach {
        $script:assigned = @()
        Mock -ModuleName Maester Invoke-MtGraphRequest { [PSCustomObject]@{ defaultUserRolePermissions = [PSCustomObject]@{ permissionGrantPoliciesAssigned = $script:assigned } } }
        Mock -ModuleName Maester Add-MtTestResultDetail { }
    }

    It 'fails the Microsoft-managed default (microsoft-user-default-recommended)' {
        $script:assigned = @('ManagePermissionGrantsForSelf.microsoft-user-default-recommended')
        Test-MtCisEnsureUserConsentToAppsDisallowed | Should -BeFalse
    }

    It 'fails consent for apps from verified publishers (microsoft-user-default-low)' {
        $script:assigned = @('ManagePermissionGrantsForSelf.microsoft-user-default-low')
        Test-MtCisEnsureUserConsentToAppsDisallowed | Should -BeFalse
    }

    It 'passes when only resource-specific consent policies are assigned' {
        $script:assigned = @('ManagePermissionGrantsForOwnedResource.microsoft-dynamically-managed-permissions-for-team')
        Test-MtCisEnsureUserConsentToAppsDisallowed | Should -BeTrue
    }

    It 'passes when no permission grant policy is assigned' {
        Test-MtCisEnsureUserConsentToAppsDisallowed | Should -BeTrue
    }
}
