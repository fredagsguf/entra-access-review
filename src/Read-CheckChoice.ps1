#Requires -Version 7.0

function Get-CheckOption {
    # What each check can do with a licence. Status is Ready, ExtraPermission or Locked.
    [CmdletBinding()]
    param([Parameter(Mandatory)] [ValidateSet('Free', 'P1', 'P2')] [string] $Licence)

    $free = $Licence -eq 'Free'
    [pscustomobject]@{ Check = 'PermanentAdmin'; Label = 'Permanent admin'; Status = 'Ready'
        Note = $Licence -eq 'P2' ? 'Tells temporary PIM access apart' : 'Every admin role counts as permanent, because PIM needs P2'
    }
    [pscustomobject]@{ Check = 'StaleAccount'; Label = 'Stale account'; Status = $free ? 'Locked' : 'Ready'
        Note = $free ? 'Needs Entra ID P1 or P2' : 'Uses sign-in dates'
    }
    [pscustomobject]@{ Check = 'MissingMfa'; Label = 'Missing MFA'; Status = $free ? 'ExtraPermission' : 'Ready'
        Note = $free ? 'Reads users one by one. Asks for one more read permission' : 'Uses the MFA registration report'
    }
}

function Read-CheckChoice {
    # Shows the checks the licence allows and returns the names of the chosen ones.
    [CmdletBinding()]
    param([Parameter(Mandatory)] [ValidateSet('Free', 'P1', 'P2')] [string] $Licence)

    $options = @(Get-CheckOption -Licence $Licence)
    Write-Host "`nThis tenant has Entra ID $Licence.`n"
    for ($i = 0; $i -lt $options.Count; $i++) {
        $key = $options[$i].Status -eq 'Locked' ? '-' : $i + 1
        Write-Host ('  {0}  {1,-16} {2}' -f $key, $options[$i].Label, $options[$i].Note)
    }

    # Enter never picks the check that asks for more access.
    $default = @($options | Where-Object Status -eq 'Ready')
    while ($true) {
        $answer = Read-Host "`nNumbers to run, such as 1,3. Press Enter for $($default.Label -join ' and ')"
        if (-not "$answer".Trim()) { return $default.Check }
        $numbers = @("$answer" -split '[,\s]+' | Where-Object { $_ } | Sort-Object -Unique)
        $bad = @($numbers | Where-Object { $_ -notmatch '^[1-9]$' -or [int]$_ -gt $options.Count -or $options[[int]$_ - 1].Status -eq 'Locked' })
        if (-not $bad) { return @($numbers | ForEach-Object { $options[[int]$_ - 1].Check }) }
        Write-Host "Not available: $($bad -join ', ')"
    }
}
