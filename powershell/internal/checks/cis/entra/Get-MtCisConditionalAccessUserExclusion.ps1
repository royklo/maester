function Get-MtCisConditionalAccessUserExclusion {
    <#
    .SYNOPSIS
        Describes the users and groups that a Conditional Access policy excludes.

    .DESCRIPTION
        CIS asks that user and group exclusions are documented and reviewed. The CIS checks do not evaluate them, so they
        show them as information. Returns 'None' when the policy excludes no user and no group.

    .PARAMETER Policy
        A Conditional Access policy as returned by Get-MtConditionalAccessPolicy.

    .EXAMPLE
        Get-MtCisConditionalAccessUserExclusion -Policy $policy

        Returns for example 'users: <user id>; groups: <group id>'.

    .OUTPUTS
        System.String
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [object] $Policy
    )

    $users = @($Policy.conditions.users.excludeUsers | Where-Object { $_ })
    $groups = @($Policy.conditions.users.excludeGroups | Where-Object { $_ })
    $parts = @()
    if ($users.Count -gt 0) { $parts += "users: $($users -join ', ')" }
    if ($groups.Count -gt 0) { $parts += "groups: $($groups -join ', ')" }

    if ($parts.Count -eq 0) { return 'None' }
    return $parts -join '; '
}
