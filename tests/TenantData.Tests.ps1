BeforeAll {
    # Stand-ins for the Microsoft module, so these tests never sign in to anything.
    function Connect-MgGraph { param($TenantId, $Scopes, $ContextScope, [switch] $NoWelcome) }
    function Get-MgContext { }
    function Invoke-MgGraphRequest { param($Method, $Uri, $OutputType) }

    Get-ChildItem "$PSScriptRoot/../src" -Filter '*.ps1' | ForEach-Object { . $_.FullName }

    function New-GraphError([string] $Code) {
        $record = [System.Management.Automation.ErrorRecord]::new([System.Exception]::new('Forbidden'), $Code, 'PermissionDenied', $null)
        $record.ErrorDetails = [System.Management.Automation.ErrorDetails]::new("{`"error`":{`"code`":`"$Code`"}}")
        $record
    }
    function New-Page($Value, $Next) { [pscustomobject]@{ value = @($Value); '@odata.nextLink' = $Next } }

    $ann = [pscustomobject]@{ id = '1'; displayName = 'Ann'; userPrincipalName = 'ann@test.example'; userType = $null; accountEnabled = $true; createdDateTime = '2020-01-01T00:00:00Z' }
    $bob = [pscustomobject]@{ id = '2'; displayName = 'Bob'; userPrincipalName = 'bob@test.example'; userType = 'Guest'; accountEnabled = $true; createdDateTime = '2020-01-01T00:00:00Z' }
    $principal = [pscustomobject]@{ '@odata.type' = '#microsoft.graph.user'; displayName = 'Ann' }
}

Describe 'Connect-Tenant' {
    It 'asks for read permissions only, for the named tenant and this process' {
        Mock Connect-MgGraph { }
        Mock Get-MgContext { [pscustomobject]@{ Scopes = 'User.Read.All', 'AuditLog.Read.All', 'RoleManagement.Read.Directory', 'LicenseAssignment.Read.All' } }
        Connect-Tenant -TenantId 'test.example'
        Should -Invoke Connect-MgGraph -Times 1 -Exactly -ParameterFilter {
            $TenantId -eq 'test.example' -and $ContextScope -eq 'Process' -and $Scopes.Count -eq 4 -and -not ($Scopes -match 'Write')
        }
    }

    It 'stops when a permission was not granted' {
        Mock Connect-MgGraph { }
        Mock Get-MgContext { [pscustomobject]@{ Scopes = @('User.Read.All') } }
        { Connect-Tenant -TenantId 'test.example' } | Should -Throw '*AuditLog.Read.All*'
    }
}

Describe 'Get-GraphItem' {
    It 'reads every page' {
        Mock Invoke-MgGraphRequest { New-Page 'b' } -ParameterFilter { $Uri -like '*page2' }
        Mock Invoke-MgGraphRequest { New-Page 'a' 'https://graph.microsoft.com/v1.0/users?page2' } -ParameterFilter { $Uri -notlike '*page2' }
        Get-GraphItem 'users' | Should -Be 'a', 'b'
    }

    It 'refuses a next link to another host' {
        Mock Invoke-MgGraphRequest { New-Page 'a' 'https://graph.microsoft.com.evil.example/v1.0/users' }
        { Get-GraphItem 'users' } | Should -Throw '*outside Microsoft Graph*'
    }
}

Describe 'A tenant with P2' {
    BeforeAll {
        Mock Write-Host { }
        Mock Invoke-MgGraphRequest {
            $user = $ann.PSObject.Copy()
            $user | Add-Member signInActivity ([pscustomobject]@{ lastSignInDateTime = '2026-12-01T10:00:00Z'; lastSuccessfulSignInDateTime = '2026-11-01T10:00:00Z' })
            New-Page $user
        } -ParameterFilter { $Uri -like '*/users[?]*' }
        Mock Invoke-MgGraphRequest { New-Page ([pscustomobject]@{ id = '1'; isMfaRegistered = $true; isMfaCapable = $false }) } -ParameterFilter { $Uri -like '*userRegistrationDetails' }
        Mock Invoke-MgGraphRequest {
            New-Page ([pscustomobject]@{ id = 'a'; principalId = '1'; principal = $principal; roleDefinition = [pscustomobject]@{ displayName = 'Global Administrator' }; assignmentType = 'Activated'; endDateTime = '2026-12-29T18:00:00Z' })
        } -ParameterFilter { $Uri -like '*roleAssignmentScheduleInstances*' }
        $data = Get-TenantData -TenantId 'test.example'
    }

    It 'has everything' { $data.unavailable.Count | Should -Be 0 }
    It 'returns sign-in dates as UTC' {
        $data.users[0].signInActivity.lastSuccessfulSignInDateTime | Should -Be ([datetime]::new(2026, 11, 1, 10, 0, 0, [DateTimeKind]::Utc))
        $data.users[0].signInActivity.lastSuccessfulSignInDateTime.Kind | Should -Be 'Utc'
    }
    It 'treats an empty userType as a member' { $data.users[0].userType | Should -Be 'Member' }
    It 'keeps activated roles apart from permanent ones' { $data.roleAssignments[0].assignmentType | Should -Be 'Activated' }
}

Describe 'A tenant without a licence' {
    BeforeAll {
        Mock Write-Host { }
        Mock Invoke-MgGraphRequest { throw (New-GraphError 'Authentication_RequestFromNonPremiumTenantOrB2CTenant') } -ParameterFilter { $Uri -like '*signInActivity*' -or $Uri -like '*userRegistrationDetails' }
        Mock Invoke-MgGraphRequest { throw (New-GraphError 'AadPremiumLicenseRequired') } -ParameterFilter { $Uri -like '*roleAssignmentScheduleInstances*' }
        Mock Invoke-MgGraphRequest { New-Page @($ann, $bob) } -ParameterFilter { $Uri -like '*/users[?]*' -and $Uri -notlike '*signInActivity*' }
        Mock Invoke-MgGraphRequest { New-Page ([pscustomobject]@{ id = 'r1'; displayName = 'Global Administrator' }) } -ParameterFilter { $Uri -like '*roleDefinitions*' }
        Mock Invoke-MgGraphRequest { New-Page ([pscustomobject]@{ id = 'a'; principalId = '1'; principal = $principal; roleDefinitionId = 'r1' }) } -ParameterFilter { $Uri -like '*/roleAssignments[?]*' }
        Mock Invoke-MgGraphRequest {
            New-Page @([pscustomobject]@{ '@odata.type' = '#microsoft.graph.passwordAuthenticationMethod' }, [pscustomobject]@{ '@odata.type' = '#microsoft.graph.phoneAuthenticationMethod'; phoneNumber = '+45 12345678' })
        } -ParameterFilter { $Uri -like '*/authentication/methods' }
    }

    It 'says which checks it cannot do' {
        $data = Get-TenantData -TenantId 'test.example'
        $data.users | Should -HaveCount 2
        $data.unavailable.Keys | Sort-Object | Should -Be 'MissingMfa', 'StaleAccount'
    }

    It 'still reads admin roles, as permanent' {
        $role = (Get-TenantData -TenantId 'test.example').roleAssignments
        $role.roleName | Should -Be 'Global Administrator'
        $role.assignmentType | Should -Be 'Assigned'
        $role.endDateTime | Should -BeNullOrEmpty
    }

    It 'reads MFA per member with -ReadMfaMethods, and keeps no phone numbers' {
        $data = Get-TenantData -TenantId 'test.example' -ReadMfaMethods
        $data.unavailable.Keys | Should -Be 'StaleAccount'
        $data.mfaRegistration | Should -HaveCount 1
        $data.mfaRegistration[0].isMfaCapable | Should -BeTrue
        $data | ConvertTo-Json -Depth 8 | Should -Not -Match '12345678'
    }
}

Describe 'Get-TenantLicence' {
    BeforeAll {
        function New-Sku($Status, $Provisioning, [string[]] $PlanIds) {
            [pscustomobject]@{ capabilityStatus = $Status; servicePlans = @($PlanIds | ForEach-Object { [pscustomobject]@{ servicePlanId = $_; provisioningStatus = $Provisioning } }) }
        }
        $p1 = '41781fb2-bc02-4b7c-bd55-b576c07bb09d'
        $p2 = 'eec0eb4f-6444-4f95-aba0-50c24d67f998'
    }
    It 'finds P2 in a bundle that also has P1' {
        Mock Invoke-MgGraphRequest { New-Page (New-Sku 'Enabled' 'Success' $p1, $p2) }
        Get-TenantLicence | Should -Be 'P2'
    }
    It 'finds P1' {
        Mock Invoke-MgGraphRequest { New-Page (New-Sku 'Enabled' 'Success' $p1) }
        Get-TenantLicence | Should -Be 'P1'
    }
    It 'ignores a cancelled subscription and a plan that is turned off' {
        Mock Invoke-MgGraphRequest { New-Page @((New-Sku 'LockedOut' 'Success' $p2), (New-Sku 'Enabled' 'Disabled' $p1)) }
        Get-TenantLicence | Should -Be 'Free'
    }
    It 'returns Free without subscriptions' {
        Mock Invoke-MgGraphRequest { [pscustomobject]@{ value = @() } }
        Get-TenantLicence | Should -Be 'Free'
    }
}

Describe 'Read-CheckChoice' {
    BeforeAll { Mock Write-Host { } }

    It 'runs everything on Enter with P1 or P2' {
        Mock Read-Host { '' }
        Read-CheckChoice -Licence P2 | Should -Be 'PermanentAdmin', 'StaleAccount', 'MissingMfa'
    }
    It 'does not pick the check with an extra permission on Enter' {
        Mock Read-Host { '' }
        Read-CheckChoice -Licence Free | Should -Be 'PermanentAdmin'
    }
    It 'lets a free tenant choose it' {
        Mock Read-Host { '1, 3' }
        Read-CheckChoice -Licence Free | Should -Be 'PermanentAdmin', 'MissingMfa'
    }
    It 'asks again after a locked or unknown number' {
        $script:answers = [System.Collections.Queue]::new(@('2', '9', 'all', '1'))
        Mock Read-Host { $script:answers.Dequeue() }
        Read-CheckChoice -Licence Free | Should -Be 'PermanentAdmin'
        Should -Invoke Read-Host -Times 4 -Exactly
    }
}

Describe 'Checks that were left out' {
    It 'are not read, and are reported as left out' {
        Mock Write-Host { }
        Mock Invoke-MgGraphRequest { New-Page @() }
        $data = Get-TenantData -TenantId 'test.example' -Licence P1 -Checks PermanentAdmin
        $data.unavailable.StaleAccount | Should -Be 'Left out of this review.'
        $data.unavailable.MissingMfa | Should -Be 'Left out of this review.'
        Should -Invoke Invoke-MgGraphRequest -Times 0 -Exactly -ParameterFilter { $Uri -like '*signInActivity*' -or $Uri -like '*userRegistrationDetails' }
    }

    It 'blames the licence, not a choice, on a free tenant' {
        Mock Write-Host { }
        Mock Invoke-MgGraphRequest { New-Page @() }
        $data = Get-TenantData -TenantId 'test.example' -Licence Free -Checks PermanentAdmin
        $data.unavailable.StaleAccount | Should -Be 'Sign-in dates need Entra ID P1 or P2.'
    }
}

Describe 'A missing permission' {
    It 'stops the review instead of looking like a free tenant' {
        Mock Write-Host { }
        Mock Invoke-MgGraphRequest { throw (New-GraphError 'Authorization_RequestDenied') }
        { Get-TenantData -TenantId 'test.example' } | Should -Throw "*refused to show 'users'*Global Reader*"
    }
}

Describe 'New-ReviewResult' {
    BeforeAll {
        $data = Get-DemoData
        function Test-PermanentAdmin { param($RoleAssignments) New-Finding PermanentAdmin Permanent g01 'Tier 1 Support' Medium 'why' 'do' }
        function Test-StaleAccount { param($Users, $ReviewDate, $StaleDays) throw 'must not run' }
        function Test-MissingMfa { param($Users, $MfaRegistration, $AdminIds) throw [System.NotImplementedException]::new() }
        $data | Add-Member unavailable @{ StaleAccount = 'no licence' }
        $result = New-ReviewResult -Data $data
    }

    It 'skips a check without data, and says why' {
        $check = $result.checks | Where-Object { $_.check -eq 'StaleAccount' }
        $check.status | Should -Be 'NotChecked'
        $check.reason | Should -Be 'no licence'
    }
    It 'reports a check that is not written as not checked' {
        ($result.checks | Where-Object { $_.check -eq 'MissingMfa' }).status | Should -Be 'NotChecked'
    }
    It 'describes flagged groups as well as users' {
        $result.principals.g01.type | Should -Be 'group'
        $result.findings | Should -HaveCount 1
    }
}
