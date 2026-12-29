#Requires -Version 7.0

function Test-StaleAccount {
    <#
    .SYNOPSIS
    Finds enabled member accounts that nobody seems to use.

    .DESCRIPTION
    Skip disabled accounts and guests. Categories:

    Stale              The last successful sign-in is StaleDays ago or more.
    NeverSignedIn      No sign-in activity at all, and the account is older than GraceDays.
    NoSuccessRecorded  There are sign-in attempts but no recorded success, and the account
                       is older than GraceDays.

    Use lastSuccessfulSignInDateTime. lastSignInDateTime also counts failed attempts.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [object[]] $Users,
        [Parameter(Mandatory)] [datetime] $ReviewDate,
        [int] $StaleDays = 90,
        [int] $GraceDays = 30
    )

    throw [System.NotImplementedException]::new('Test-StaleAccount is not written yet.')
}
