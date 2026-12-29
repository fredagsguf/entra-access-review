# Entra access review

A read-only PowerShell tool that answers one question about a Microsoft Entra ID tenant: which accounts should someone look at first, and why?

> **Work in progress.** The demo data and tests are in place. The checks, the report and the Microsoft Graph connection are not written yet, so the tests for the checks fail for now.

## What version 1 will check

| Check | Flags |
|---|---|
| Stale accounts | Enabled accounts with no successful sign-in for 90 days, or none at all |
| Missing MFA | Enabled accounts without a usable MFA method, admins first |
| Permanent admins | Admin roles that are always active and never expire |

Version 1 leaves out guests in the first two checks, app secrets and automatic fixes.

## Progress

- [x] Demo data for a fictional company
- [x] Tests that describe what each check should find
- [ ] The three checks
- [ ] HTML and CSV report
- [ ] Microsoft Graph connection

## Run the tests

You need PowerShell 7 and Pester 5. No tenant is needed.

```powershell
Install-Module Pester -MinimumVersion 5.0 -MaximumVersion 5.99 -Scope CurrentUser
Invoke-Pester ./tests
```

## Design choices

- **The checks never call Graph.** They take data in and return findings, so they can be tested without a tenant.
- **Missing data is not good news.** If something could not be read, the tool says so instead of reporting zero findings.
- **Successful sign-ins only.** `lastSignInDateTime` also counts failed attempts, so an unused account under attack can look active.
- **Exceptions stay visible.** Emergency access accounts are marked as accepted, not hidden.

## Permissions and licences

The Graph connection is planned to use three read-only permissions: `User.Read.All`, `AuditLog.Read.All` and `RoleManagement.Read.Directory`. Sign-in activity needs Entra ID P1 or P2, and Privileged Identity Management data needs P2.

## Handle reports with care

A real report is a list of weak accounts. The `output/` folder, HTML files and CSV files are ignored by Git. Keep them out of issues and screenshots too. All people and accounts in `demo/` are made up.

## Licence

[MIT](LICENSE)
