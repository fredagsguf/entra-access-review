#Requires -Version 7.0
<#
.SYNOPSIS
Finds the Entra ID accounts someone should look at first, and opens them in the review site.

.DESCRIPTION
Reads only. Nothing is changed in the tenant. The results are written to site/data/results.js
on this computer. They list weak accounts, so Git ignores the file. Delete it when you are done.

.PARAMETER TenantId
The tenant to review, as a domain (contoso.onmicrosoft.com) or an ID.

.PARAMETER Checks
The checks to run. Leave it out to see the tenant's licence and choose from a menu.
Without Entra ID P1 or P2, MissingMfa reads each user's MFA methods and asks for one more
read permission (UserAuthenticationMethod.Read.All).

.PARAMETER DemoData
Uses the fictional company instead of a tenant.

.EXAMPLE
./Invoke-AccessReview.ps1 -DemoData

.EXAMPLE
./Invoke-AccessReview.ps1 -TenantId contoso.onmicrosoft.com -Checks PermanentAdmin, MissingMfa
#>
[CmdletBinding(DefaultParameterSetName = 'Tenant')]
param(
    [Parameter(Mandatory, ParameterSetName = 'Tenant')] [string] $TenantId,
    [Parameter(ParameterSetName = 'Tenant')] [ValidateSet('PermanentAdmin', 'StaleAccount', 'MissingMfa')] [string[]] $Checks,
    [Parameter(Mandatory, ParameterSetName = 'Demo')] [switch] $DemoData,
    [ValidateRange(1, 3650)] [int] $StaleDays = 90,
    [string] $OutputPath = (Join-Path $PSScriptRoot 'site' 'data' 'results.js'),
    [switch] $NoOpen
)

$ErrorActionPreference = 'Stop'
Get-ChildItem -Path (Join-Path $PSScriptRoot 'src') -Filter '*.ps1' | ForEach-Object { . $_.FullName }

if ($DemoData) { $data = Get-DemoData }
else {
    try {
        Connect-Tenant -TenantId $TenantId
        $licence = Get-TenantLicence
        if (-not $Checks) { $Checks = Read-CheckChoice -Licence $licence }

        $perUser = $licence -eq 'Free' -and 'MissingMfa' -in $Checks
        if ($perUser) { Connect-Tenant -TenantId $TenantId -ReadMfaMethods }
        $data = Get-TenantData -TenantId $TenantId -Licence $licence -Checks $Checks -ReadMfaMethods:$perUser
    }
    finally {
        if (Get-Command Disconnect-MgGraph -ErrorAction Ignore) { $null = Disconnect-MgGraph -ErrorAction Ignore }
    }
    # Accounts that are allowed to break a rule, such as emergency access accounts.
    $exceptionFile = Join-Path $PSScriptRoot 'exceptions.json'
    if (Test-Path $exceptionFile) { $data.exceptions = @(Get-Content $exceptionFile -Raw | ConvertFrom-Json) }
}

$result = New-ReviewResult -Data $data -StaleDays $StaleDays
$json = $result | ConvertTo-Json -Depth 8 -EscapeHandling EscapeHtml
[System.IO.File]::WriteAllText($OutputPath, "window.reviewData = $json;`n")

Write-Host "`n$($result.accountsChecked) accounts read, $($result.principals.Count) flagged."
foreach ($check in $result.checks) {
    $line = if ($check.status -eq 'Done') { "$(@($result.findings | Where-Object check -eq $check.check).Count) findings" } else { "not checked. $($check.reason)" }
    Write-Host "  $($check.check): $line"
}
if (-not $NoOpen) { Invoke-Item (Join-Path $PSScriptRoot 'site' 'index.html') }
