BeforeAll {
    . "$PSScriptRoot/../src/Get-DemoData.ps1"
    $data = Get-DemoData
}

Describe 'Demo data' {
    It 'has 30 users with unique ids' {
        $data.users | Should -HaveCount 30
        $data.users.id | Sort-Object -Unique | Should -HaveCount 30
    }

    It 'only uses the reserved .example domain' {
        $data.users.userPrincipalName | Should -Match '@havbrise\.example$'
    }

    It 'parses dates as UTC' {
        $data.reviewDate | Should -BeOfType [datetime]
        $data.reviewDate.Kind | Should -Be 'Utc'
    }

    It 'only has MFA records and user role assignments for known users' {
        $data.mfaRegistration.id | Should -BeIn $data.users.id
        ($data.roleAssignments | Where-Object principalType -eq 'user').principalId | Should -BeIn $data.users.id
    }
}
