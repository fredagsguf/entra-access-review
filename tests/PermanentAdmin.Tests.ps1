BeforeAll {
    . "$PSScriptRoot/../src/Get-DemoData.ps1"
    . "$PSScriptRoot/../src/New-Finding.ps1"
    . "$PSScriptRoot/../src/Test-PermanentAdmin.ps1"
    $data = Get-DemoData
}

Describe 'Test-PermanentAdmin' {
    BeforeAll {
        $findings = @(Test-PermanentAdmin -RoleAssignments $data.roleAssignments)
    }

    It 'returns <Count> finding(s) for <Name>: <Why>' -ForEach @(
        @{ Id = 'u04'; Name = 'Emil Brandt'; Count = 1; Why = 'permanent Global Administrator' }
        @{ Id = 'u03'; Name = 'Sara Lindqvist'; Count = 2; Why = 'two permanent roles' }
        @{ Id = 'u27'; Name = 'Break Glass 01'; Count = 1; Why = 'exceptions are still found' }
        @{ Id = 'g01'; Name = 'Tier 1 Support'; Count = 1; Why = 'role given to a group' }
        @{ Id = 's01'; Name = 'Backup Automation'; Count = 1; Why = 'role given to a service principal' }
        @{ Id = 'u02'; Name = 'Jonas Kvist'; Count = 0; Why = 'activated through PIM' }
        @{ Id = 'u05'; Name = 'Amina Yusuf'; Count = 0; Why = 'assignment has an end date' }
    ) {
        @($findings | Where-Object PrincipalId -eq $Id) | Should -HaveCount $Count
    }

    It 'finds nothing else' {
        $findings | Should -HaveCount 6
    }
}
