#Requires -Version 7.0

function Connect-Tenant {
    <#
    .SYNOPSIS
    Signs in to one tenant with read-only permissions.

    .DESCRIPTION
    The tenant must be named, so a browser that is already signed in somewhere else cannot
    make the tool read the wrong organisation. The sign-in lives in this process only and is
    not saved to disk.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $TenantId,
        [switch] $ReadMfaMethods
    )

    if (-not (Get-Command Connect-MgGraph -ErrorAction Ignore)) {
        throw 'Microsoft Graph PowerShell is missing. Run: Install-Module Microsoft.Graph.Authentication -Scope CurrentUser'
    }

    $scopes = @('User.Read.All', 'AuditLog.Read.All', 'RoleManagement.Read.Directory', 'LicenseAssignment.Read.All')
    if ($ReadMfaMethods) { $scopes += 'UserAuthenticationMethod.Read.All' }

    Connect-MgGraph -TenantId $TenantId -Scopes $scopes -ContextScope Process -NoWelcome -ErrorAction Stop

    $granted = @((Get-MgContext).Scopes)
    $missing = @($scopes | Where-Object { $_ -notin $granted })
    if ($missing) {
        throw "These permissions were not granted: $($missing -join ', '). An administrator must approve them."
    }
}
