# Entra access review

**Find the Microsoft Entra ID accounts that need attention first, see why, and record what you decided.**

![The review site. On the left, accounts with a 12-month strip of when they last signed in. On the right, the evidence for one account and a decision form.](docs/images/review.png)

Entra access review reads a tenant, never changes it, and opens the results in a site on your own computer. The people and company in these pictures are made up.

> **Status: in development.** The site, the licence menu and the Microsoft Graph connection are built. The three checks are not written yet, so a run against a tenant reports them as "not checked". The findings in the mock review are samples. The connection is tested with simulated responses, not yet with a real tenant.

## See who has gone quiet

Every account gets a strip of the last 12 months on the same scale. A ring marks the last successful sign-in, and orange marks the time past your limit. Long gaps stand out as you scroll.

Failed attempts have their own mark, so an unused account that someone is trying to get into does not look active.

## Decide, and keep the reason

![Three decided accounts in the light theme, marked as to fix, risk accepted or not an issue.](docs/images/decisions.png)

- **Fix it**, with an optional note.
- **Accept the risk**, with a reason and a date. When the date passes, the account comes back for review.
- **Not an issue**, with a reason.

Export everything to CSV when you are done. Decisions are saved only in your browser.

## Works with the licence you have

<img src="docs/images/licence-free.png" alt="Entra ID Free: permanent admins are checked, stale accounts are locked, and missing MFA is optional." width="640">

The tool finds out which licence the tenant has and offers the checks it allows. A check that could not run says so, and is never shown as zero findings.

| Check | Finds | Free | P1 | P2 |
|---|---|---|---|---|
| Permanent admin | Admin roles that are always active and never expire | Yes | Yes | Yes, and it tells temporary PIM access apart |
| Stale account | Enabled accounts with no successful sign-in for 90 days, or none at all | No | Yes | Yes |
| Missing MFA | Enabled accounts without a usable MFA method, admins first | Optional, with one more permission | Yes | Yes |

## On your phone too

<p>
  <img src="docs/images/phone-list.png" alt="The account list on a phone" width="300">
  &nbsp;
  <img src="docs/images/phone-account.png" alt="One account on a phone" width="300">
</p>

Dark and light themes, full keyboard use, and screens down to 320 pixels wide.

## Try it

Download the repository and open `site/index.html` in a browser. There is nothing to install.

Without a tenant, the site is marked **Mock** and shows a fictional company. Switch checks on and off, or preview what each licence can check.

## Review a tenant

Only review a tenant you are allowed to review. You need PowerShell 7.

```powershell
Install-Module Microsoft.Graph.Authentication -Scope CurrentUser
./Invoke-AccessReview.ps1 -TenantId contoso.onmicrosoft.com
```

Sign in through Microsoft, and choose from the checks your licence allows:

```text
This tenant has Entra ID Free.

  1  Permanent admin  Every admin role counts as permanent, because PIM needs P2
  -  Stale account    Needs Entra ID P1 or P2
  3  Missing MFA      Reads users one by one. Asks for one more read permission
```

The results then open in the site. To skip the menu, name the checks: `-Checks PermanentAdmin, MissingMfa`. To change the limit for stale accounts, add `-StaleDays 60`.

The account you sign in with needs a role that can read this, such as Global Reader. An administrator must approve the permissions the first time.

<details>
<summary>Permissions it asks for</summary>

| Permission | Used for |
|---|---|
| `User.Read.All` | Users |
| `AuditLog.Read.All` | Sign-in dates and the MFA report |
| `RoleManagement.Read.Directory` | Admin roles |
| `LicenseAssignment.Read.All` | Which licence the tenant has |
| `UserAuthenticationMethod.Read.All` | Only if you choose the MFA check without P1 or P2. The tool keeps the kind of method, never phone numbers |

</details>

<details>
<summary>Accept known exceptions, such as emergency access accounts</summary>

Create `exceptions.json` next to the script. These accounts stay visible, marked as accepted.

```json
[{ "principalId": "00000000-0000-0000-0000-000000000000", "reason": "Emergency access account" }]
```

</details>

## Your data stays with you

- **Read-only.** Every request to Microsoft Graph is a GET, and every permission is a read permission.
- **On your computer.** The site makes no network requests. The sign-in is not saved to disk.
- **Handle results with care.** They are a list of weak accounts, saved in `site/data/results.js`. Git ignores that file, `exceptions.json` and CSV files. Never put them online, and delete them when you are done.

## What it does not do

It does not check guests for sign-ins or MFA, admins who get a role through a group, or app secrets. It checks whether MFA is registered and usable, not whether Conditional Access requires it. It does not fix anything for you.

## Development

- [x] Review site with decisions and CSV export
- [x] Microsoft Graph connection and licence menu, tested with simulated responses
- [x] Tests that describe what each check should find
- [ ] The three checks
- [ ] First run against a real test tenant

Run the tests with Pester 5. No tenant is needed. The tests for the unwritten checks fail for now.

```powershell
Install-Module Pester -MinimumVersion 5.0 -MaximumVersion 5.99 -Scope CurrentUser
Invoke-Pester ./tests
```

The checks never call Graph. They take data in and return findings, so they can be tested without a tenant.

## Licence

[MIT](LICENSE). The site uses the Albert Sans font, under the [SIL Open Font License](site/AlbertSans-OFL.txt).
