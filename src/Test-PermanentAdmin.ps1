#Requires -Version 7.0

function Test-PermanentAdmin {
    <#
    .SYNOPSIS
    Finds admin role assignments that never expire.

    .DESCRIPTION
    Return one finding per assignment, with category Permanent, when assignmentType is
    Assigned and there is no endDateTime. Activated means just-in-time access through PIM,
    so it is not a finding.

    Principals can be users, groups or service principals. Exceptions, such as emergency
    access accounts, are still returned here. They are marked as accepted later.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [object[]] $RoleAssignments
    )

    throw [System.NotImplementedException]::new('Test-PermanentAdmin is not written yet.')
}
