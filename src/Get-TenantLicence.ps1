#Requires -Version 7.0

function Get-TenantLicence {
    <#
    .SYNOPSIS
    Returns the tenant's Entra ID licence: Free, P1 or P2.

    .DESCRIPTION
    Looks for the service plans, not product names, because P1 and P2 are also part of bundles
    such as Microsoft 365. The licence decides what the menu offers. If Graph still refuses to
    return something, Get-TenantData reports that check as not done.
    #>
    [CmdletBinding()]
    param()

    $p1 = '41781fb2-bc02-4b7c-bd55-b576c07bb09d'
    $p2 = 'eec0eb4f-6444-4f95-aba0-50c24d67f998'
    $plans = @(Get-GraphItem 'subscribedSkus' |
            Where-Object capabilityStatus -in 'Enabled', 'Warning' |
            ForEach-Object servicePlans |
            Where-Object provisioningStatus -eq 'Success' |
            ForEach-Object servicePlanId)

    if ($p2 -in $plans) { 'P2' } elseif ($p1 -in $plans) { 'P1' } else { 'Free' }
}
