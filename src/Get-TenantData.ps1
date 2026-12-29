#Requires -Version 7.0

$script:GraphRoot = 'https://graph.microsoft.com/'

function Get-GraphItem {
    # Reads every page of a list. Only GET, and only from Microsoft Graph.
    [CmdletBinding()]
    param([Parameter(Mandatory)] [string] $Path)

    $uri = "$($script:GraphRoot)v1.0/$Path"
    while ($uri) {
        if (-not $uri.StartsWith($script:GraphRoot, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Refused to follow a link outside Microsoft Graph: $uri"
        }
        try { $page = Invoke-MgGraphRequest -Method GET -Uri $uri -OutputType PSObject -ErrorAction Stop }
        catch {
            if ((Test-LicenceError $_) -or "$($_.ErrorDetails.Message) $($_.Exception.Message)" -notmatch 'Authorization_RequestDenied|accessDenied|Forbidden') { throw }
            throw "Microsoft Graph refused to show '$($Path -replace '\?.*')'. Sign in with an account that can read it, such as a Global Reader."
        }
        $page.value
        $uri = $page.'@odata.nextLink'
    }
}

function Test-LicenceError {
    # True only when Graph says the tenant lacks a licence. A missing permission or role also
    # gives 403, and must stop the review instead of looking like a free tenant.
    [CmdletBinding()]
    param([Parameter(Mandatory)] [System.Management.Automation.ErrorRecord] $ErrorRecord)

    "$($ErrorRecord.ErrorDetails.Message) $($ErrorRecord.Exception.Message)" -match 'NonPremiumTenant|PremiumLicenseRequired|premium licen[sc]e'
}

function ConvertTo-Utc {
    [CmdletBinding()]
    param($Value)

    if ($null -eq $Value -or $Value -eq '') { return $null }
    if ($Value -is [datetime]) { return $Value.ToUniversalTime() }
    [datetimeoffset]::Parse($Value, [cultureinfo]::InvariantCulture).UtcDateTime
}

function Get-TenantUser {
    [CmdletBinding()]
    param([switch] $WithSignIn)

    $select = 'id,displayName,userPrincipalName,jobTitle,userType,accountEnabled,createdDateTime'
    if ($WithSignIn) { $select += ',signInActivity' }

    foreach ($user in Get-GraphItem "users?`$select=$select&`$top=500") {
        $activity = $user.signInActivity
        [pscustomobject]@{
            id                = $user.id
            displayName       = $user.displayName
            userPrincipalName = $user.userPrincipalName
            jobTitle          = $user.jobTitle
            userType          = $user.userType ? $user.userType : 'Member' # empty on some old accounts
            accountEnabled    = [bool] $user.accountEnabled
            createdDateTime   = ConvertTo-Utc $user.createdDateTime
            signInActivity    = if ($activity) {
                [pscustomobject]@{
                    lastSignInDateTime           = ConvertTo-Utc $activity.lastSignInDateTime
                    lastSuccessfulSignInDateTime = ConvertTo-Utc $activity.lastSuccessfulSignInDateTime
                }
            }
        }
    }
}

function Get-MfaFromMethod {
    # Works without a licence: reads which kinds of method each user has. Only the kind is
    # kept, never phone numbers or device names. It cannot see whether policy allows a method.
    [CmdletBinding()]
    param([Parameter(Mandatory)] [object[]] $Users)

    # A password is not a second factor, email is only for password reset, and a temporary pass expires.
    $notMfa = 'passwordAuthenticationMethod', 'emailAuthenticationMethod', 'temporaryAccessPassAuthenticationMethod'
    foreach ($user in $Users | Where-Object { $_.accountEnabled -and $_.userType -eq 'Member' }) {
        $kinds = @(Get-GraphItem "users/$($user.id)/authentication/methods" |
                ForEach-Object { $_.'@odata.type' -replace '^#microsoft\.graph\.' })
        $registered = @($kinds | Where-Object { $_ -notin $notMfa }).Count -gt 0
        [pscustomobject]@{ id = $user.id; isMfaRegistered = $registered; isMfaCapable = $registered }
    }
}

function ConvertTo-RoleAssignment {
    [CmdletBinding()]
    param($Item, [string] $RoleName, [string] $AssignmentType, $EndDateTime)

    $type = "$($Item.principal.'@odata.type')" -replace '^#microsoft\.graph\.'
    [pscustomobject]@{
        id                   = $Item.id
        principalId          = $Item.principalId
        principalDisplayName = $Item.principal.displayName ? $Item.principal.displayName : "Unknown ($($Item.principalId))"
        principalType        = $type ? $type : 'unknown'
        roleName             = $RoleName
        assignmentType       = $AssignmentType
        endDateTime          = ConvertTo-Utc $EndDateTime
    }
}

function Get-TenantRole {
    [CmdletBinding()]
    param()

    try {
        $items = @(Get-GraphItem 'roleManagement/directory/roleAssignmentScheduleInstances?$expand=principal,roleDefinition')
        foreach ($item in $items) {
            ConvertTo-RoleAssignment $item $item.roleDefinition.displayName $item.assignmentType $item.endDateTime
        }
    }
    catch {
        if (-not (Test-LicenceError $_)) { throw }
        # Without PIM a role cannot be activated or given an end date, so every assignment is permanent.
        $names = @{}
        foreach ($role in Get-GraphItem 'roleManagement/directory/roleDefinitions?$select=id,displayName') { $names[$role.id] = $role.displayName }
        foreach ($item in Get-GraphItem 'roleManagement/directory/roleAssignments?$expand=principal') {
            ConvertTo-RoleAssignment $item $names[$item.roleDefinitionId] 'Assigned' $null
        }
    }
}

function Get-TenantData {
    <#
    .SYNOPSIS
    Reads a tenant and returns the same shape as Get-DemoData.

    .DESCRIPTION
    What the licence does not allow is named in "unavailable", with the reason. The check that
    needs it is then skipped. Any other error stops the review.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $TenantId,
        [string] $Licence,
        [string[]] $Checks = @('PermanentAdmin', 'StaleAccount', 'MissingMfa'),
        [switch] $ReadMfaMethods
    )

    $unavailable = @{}
    foreach ($name in 'PermanentAdmin', 'StaleAccount', 'MissingMfa') {
        if ($name -notin $Checks) { $unavailable.$name = 'Left out of this review.' }
    }
    $noSignIn = 'Sign-in dates need Entra ID P1 or P2.'
    if ($Licence -eq 'Free' -and $unavailable.StaleAccount) { $unavailable.StaleAccount = $noSignIn }

    Write-Host 'Reading users...'
    try { $users = @(Get-TenantUser -WithSignIn:('StaleAccount' -in $Checks)) }
    catch {
        if (-not (Test-LicenceError $_)) { throw }
        $unavailable.StaleAccount = $noSignIn
        $users = @(Get-TenantUser)
    }

    $mfa = @()
    if ('MissingMfa' -in $Checks) {
        Write-Host 'Reading MFA status...'
        if ($ReadMfaMethods) { $mfa = @(Get-MfaFromMethod -Users $users) }
        else {
            try {
                $mfa = @(Get-GraphItem 'reports/authenticationMethods/userRegistrationDetails' |
                        Select-Object id, isMfaRegistered, isMfaCapable)
            }
            catch {
                if (-not (Test-LicenceError $_)) { throw }
                $unavailable.MissingMfa = 'The MFA report needs Entra ID P1 or P2.'
            }
        }
    }

    Write-Host 'Reading admin roles...'
    [pscustomobject]@{
        id              = $TenantId
        company         = $TenantId
        demo            = $false
        licence         = $Licence
        reviewDate      = [datetime]::UtcNow
        users           = $users
        mfaRegistration = $mfa
        roleAssignments = @(Get-TenantRole)
        exceptions      = @()
        unavailable     = $unavailable
    }
}
