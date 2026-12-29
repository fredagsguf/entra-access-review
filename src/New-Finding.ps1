#Requires -Version 7.0

function New-Finding {
    <#
    .SYNOPSIS
    Creates one finding. Every check returns these, so the report can treat them alike.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [ValidateSet('StaleAccount', 'MissingMfa', 'PermanentAdmin')] [string] $Check,
        [Parameter(Mandatory)] [string] $Category,
        [Parameter(Mandatory)] [string] $PrincipalId,
        [Parameter(Mandatory)] [string] $DisplayName,
        [Parameter(Mandatory)] [ValidateSet('High', 'Medium', 'Low')] [string] $Severity,
        [Parameter(Mandatory)] [string] $Reason,
        [Parameter(Mandatory)] [string] $SuggestedAction
    )

    [pscustomobject]@{
        Check           = $Check
        Category        = $Category
        PrincipalId     = $PrincipalId
        DisplayName     = $DisplayName
        Severity        = $Severity
        Reason          = $Reason
        SuggestedAction = $SuggestedAction
    }
}
