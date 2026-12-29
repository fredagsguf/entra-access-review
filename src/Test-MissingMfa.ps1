#Requires -Version 7.0

function Test-MissingMfa {
    <#
    .SYNOPSIS
    Finds enabled member accounts that cannot complete MFA.

    .DESCRIPTION
    Skip disabled accounts and guests. Categories:

    MissingMfa  isMfaCapable is false.
    MfaUnknown  The account has no registration record. Report it as unknown, never as fine.

    Accounts in AdminIds get severity High. This checks whether MFA is registered and
    usable, not whether Conditional Access enforces it.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [object[]] $Users,
        [Parameter(Mandatory)] [object[]] $MfaRegistration,
        [string[]] $AdminIds = @()
    )

    throw [System.NotImplementedException]::new('Test-MissingMfa is not written yet.')
}
