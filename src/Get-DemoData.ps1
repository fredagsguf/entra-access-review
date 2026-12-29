#Requires -Version 7.0

function Get-DemoData {
    <#
    .SYNOPSIS
    Loads the fictional company. The object has the same shape the Graph code will return.
    #>
    [CmdletBinding()]
    param(
        [string] $Path = (Join-Path $PSScriptRoot '..' 'demo' 'company.json')
    )

    Get-Content -Path $Path -Raw -Encoding utf8 | ConvertFrom-Json
}
