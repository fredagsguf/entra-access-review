BeforeAll {
    . "$PSScriptRoot/../src/Get-DemoData.ps1"
    . "$PSScriptRoot/../src/New-Finding.ps1"
    . "$PSScriptRoot/../src/Test-MissingMfa.ps1"
    $data = Get-DemoData
}

Describe 'Test-MissingMfa' {
    BeforeAll {
        $findings = @(Test-MissingMfa -Users $data.users -MfaRegistration $data.mfaRegistration -AdminIds 'u04')
    }

    It 'flags <Name> as <Category>: <Why>' -ForEach @(
        @{ Id = 'u04'; Name = 'Emil Brandt'; Category = 'MissingMfa'; Why = 'admin with nothing registered' }
        @{ Id = 'u06'; Name = 'Peter Aagaard'; Category = 'MissingMfa'; Why = 'nothing registered' }
        @{ Id = 'u08'; Name = 'Oliver Stenberg'; Category = 'MissingMfa'; Why = 'registered a method the policy does not allow' }
        @{ Id = 'u13'; Name = 'Noah Winther'; Category = 'MissingMfa'; Why = 'nothing registered' }
        @{ Id = 'u14'; Name = 'Laura Bek'; Category = 'MissingMfa'; Why = 'nothing registered yet' }
        @{ Id = 'u21'; Name = 'Mikkel Juhl'; Category = 'MissingMfa'; Why = 'nothing registered' }
        @{ Id = 'u25'; Name = 'Oscar Lund'; Category = 'MfaUnknown'; Why = 'no registration record' }
    ) {
        $match = @($findings | Where-Object PrincipalId -eq $Id)
        $match | Should -HaveCount 1
        $match[0].Category | Should -Be $Category
    }

    It 'does not flag <Name>: <Why>' -ForEach @(
        @{ Id = 'u01'; Name = 'Mette Holm'; Why = 'MFA works' }
        @{ Id = 'u15'; Name = 'Viktor Dahl'; Why = 'disabled, so Graph has no record' }
        @{ Id = 'u28'; Name = 'Johan Berg'; Why = 'guests are out of scope' }
    ) {
        $findings.PrincipalId | Should -Not -Contain $Id
    }

    It 'finds nothing else' {
        $findings | Should -HaveCount 7
    }

    It 'rates admins High and others lower' {
        ($findings | Where-Object PrincipalId -eq 'u04').Severity | Should -Be 'High'
        ($findings | Where-Object PrincipalId -eq 'u06').Severity | Should -Not -Be 'High'
    }
}
