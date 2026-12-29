#Requires -Version 7.0

function New-ReviewResult {
    <#
    .SYNOPSIS
    Runs the checks and returns what the site shows.

    .DESCRIPTION
    Each check ends as Done or NotChecked with a reason, so missing data never looks like
    zero findings.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)] $Data, [int] $StaleDays = 90)

    $adminIds = @($Data.roleAssignments | Where-Object principalType -eq 'user' | ForEach-Object principalId | Sort-Object -Unique)
    $checks = [ordered]@{
        PermanentAdmin = { if ($Data.roleAssignments) { Test-PermanentAdmin -RoleAssignments $Data.roleAssignments } }
        StaleAccount   = { Test-StaleAccount -Users $Data.users -ReviewDate $Data.reviewDate -StaleDays $StaleDays }
        MissingMfa     = { Test-MissingMfa -Users $Data.users -MfaRegistration $Data.mfaRegistration -AdminIds $adminIds }
    }

    $findings = [System.Collections.Generic.List[object]]::new()
    $status = foreach ($name in $checks.Keys) {
        $reason = $Data.unavailable.$name
        if (-not $reason) {
            try { foreach ($finding in & $checks[$name]) { $findings.Add($finding) } }
            catch [System.NotImplementedException] { $reason = 'This check is not written yet.' }
        }
        [ordered]@{ check = $name; status = $reason ? 'NotChecked' : 'Done'; reason = $reason }
    }

    $users = @{}; foreach ($user in $Data.users) { $users[$user.id] = $user }
    $mfa = @{}; foreach ($record in $Data.mfaRegistration) { $mfa[$record.id] = $record }
    $principals = [ordered]@{}
    foreach ($id in $findings.PrincipalId | Sort-Object -Unique) {
        $assigned = @($Data.roleAssignments | Where-Object principalId -eq $id)
        $user = $users[$id]
        $principals[$id] = [ordered]@{
            displayName       = $user ? $user.displayName : $assigned[0].principalDisplayName
            type              = $user ? 'user' : $assigned[0].principalType
            userPrincipalName = $user.userPrincipalName
            jobTitle          = $user.jobTitle
            created           = $user.createdDateTime
            lastSuccess       = $user.signInActivity.lastSuccessfulSignInDateTime
            lastAttempt       = $user.signInActivity.lastSignInDateTime
            mfaCapable        = $mfa[$id].isMfaCapable
            roles             = @($assigned | ForEach-Object { [ordered]@{ role = $_.roleName; type = $_.assignmentType; ends = $_.endDateTime } })
        }
    }

    [ordered]@{
        id              = $Data.id ? $Data.id : 'demo'
        company         = $Data.company
        demo            = $Data.demo -ne $false
        licence         = $Data.licence
        reviewDate      = $Data.reviewDate
        accountsChecked = @($Data.users).Count
        staleDays       = $StaleDays
        checks          = @($status)
        principals      = $principals
        findings        = @($findings | ForEach-Object {
                [ordered]@{
                    check = $_.Check; category = $_.Category; principalId = $_.PrincipalId
                    severity = $_.Severity; reason = $_.Reason; suggestedAction = $_.SuggestedAction
                }
            })
        exceptions      = @($Data.exceptions | ForEach-Object { [ordered]@{ principalId = $_.principalId; reason = $_.reason } })
    }
}
