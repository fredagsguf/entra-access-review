BeforeAll {
    . "$PSScriptRoot/../src/Get-DemoData.ps1"
    . "$PSScriptRoot/../src/New-Finding.ps1"
    . "$PSScriptRoot/../src/Test-StaleAccount.ps1"
    $data = Get-DemoData
}

Describe 'Test-StaleAccount' {
    BeforeAll {
        $findings = @(Test-StaleAccount -Users $data.users -ReviewDate $data.reviewDate)
    }

    It 'flags <Name> as <Category>: <Why>' -ForEach @(
        @{ Id = 'u04'; Name = 'Emil Brandt'; Category = 'Stale'; Why = 'last success 214 days ago' }
        @{ Id = 'u09'; Name = 'Lucas Friis'; Category = 'Stale'; Why = 'exactly 90 days ago' }
        @{ Id = 'u11'; Name = 'Tomasz Zielinski'; Category = 'Stale'; Why = 'recent attempts all failed' }
        @{ Id = 'u13'; Name = 'Noah Winther'; Category = 'NeverSignedIn'; Why = 'old account, never used' }
        @{ Id = 'u19'; Name = 'Magnus Toft'; Category = 'NoSuccessRecorded'; Why = 'attempts, but no recorded success' }
    ) {
        $match = @($findings | Where-Object PrincipalId -eq $Id)
        $match | Should -HaveCount 1
        $match[0].Category | Should -Be $Category
    }

    It 'does not flag <Name>: <Why>' -ForEach @(
        @{ Id = 'u10'; Name = 'Ida Nyborg'; Why = '89 days ago' }
        @{ Id = 'u14'; Name = 'Laura Bek'; Why = 'new account in the grace period' }
        @{ Id = 'u15'; Name = 'Viktor Dahl'; Why = 'already disabled' }
        @{ Id = 'u28'; Name = 'Johan Berg'; Why = 'guests are out of scope' }
    ) {
        $findings.PrincipalId | Should -Not -Contain $Id
    }

    It 'finds nothing else' {
        $findings | Should -HaveCount 5
    }

    It 'respects a custom StaleDays' {
        $strict = @(Test-StaleAccount -Users $data.users -ReviewDate $data.reviewDate -StaleDays 60)
        $strict.PrincipalId | Should -Contain 'u10'
    }
}
