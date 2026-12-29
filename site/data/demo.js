// Sample findings for the fictional company in demo/company.json.
// The checks in src/ will write the same shape to results.js.
window.reviewData = {
  "company": "Havbrise Freight",
  "demo": true,
  "reviewDate": "2026-12-29T12:00:00Z",
  "accountsChecked": 30,
  "staleDays": 90,
  "principals": {
    "g01": {
      "displayName": "Tier 1 Support",
      "type": "group",
      "roles": [
        {
          "role": "Helpdesk Administrator",
          "type": "Assigned",
          "ends": null
        }
      ]
    },
    "s01": {
      "displayName": "Backup Automation",
      "type": "servicePrincipal",
      "roles": [
        {
          "role": "Directory Readers",
          "type": "Assigned",
          "ends": null
        }
      ]
    },
    "u03": {
      "displayName": "Sara Lindqvist",
      "type": "user",
      "userPrincipalName": "sara.lindqvist@havbrise.example",
      "jobTitle": "System Administrator",
      "created": "2022-11-20T12:00:00Z",
      "lastSuccess": "2026-12-28T12:00:00Z",
      "lastAttempt": "2026-12-28T12:00:00Z",
      "mfaCapable": true,
      "roles": [
        {
          "role": "Exchange Administrator",
          "type": "Assigned",
          "ends": null
        },
        {
          "role": "SharePoint Administrator",
          "type": "Assigned",
          "ends": null
        }
      ]
    },
    "u04": {
      "displayName": "Emil Brandt",
      "type": "user",
      "userPrincipalName": "emil.brandt@havbrise.example",
      "jobTitle": "System Administrator",
      "created": "2022-05-04T12:00:00Z",
      "lastSuccess": "2026-05-29T12:00:00Z",
      "lastAttempt": "2026-05-29T12:00:00Z",
      "mfaCapable": false,
      "roles": [
        {
          "role": "Global Administrator",
          "type": "Assigned",
          "ends": null
        }
      ]
    },
    "u06": {
      "displayName": "Peter Aagaard",
      "type": "user",
      "userPrincipalName": "peter.aagaard@havbrise.example",
      "jobTitle": "Finance Director",
      "created": "2021-07-08T12:00:00Z",
      "lastSuccess": "2026-12-26T12:00:00Z",
      "lastAttempt": "2026-12-26T12:00:00Z",
      "mfaCapable": false,
      "roles": []
    },
    "u08": {
      "displayName": "Oliver Stenberg",
      "type": "user",
      "userPrincipalName": "oliver.stenberg@havbrise.example",
      "jobTitle": "Accountant",
      "created": "2025-04-18T12:00:00Z",
      "lastSuccess": "2026-12-28T12:00:00Z",
      "lastAttempt": "2026-12-28T12:00:00Z",
      "mfaCapable": false,
      "roles": []
    },
    "u09": {
      "displayName": "Lucas Friis",
      "type": "user",
      "userPrincipalName": "lucas.friis@havbrise.example",
      "jobTitle": "Warehouse Lead",
      "created": "2023-06-08T12:00:00Z",
      "lastSuccess": "2026-09-30T12:00:00Z",
      "lastAttempt": "2026-09-30T12:00:00Z",
      "mfaCapable": true,
      "roles": []
    },
    "u11": {
      "displayName": "Tomasz Zielinski",
      "type": "user",
      "userPrincipalName": "tomasz.zielinski@havbrise.example",
      "jobTitle": "Forklift Operator",
      "created": "2025-01-28T12:00:00Z",
      "lastSuccess": "2026-08-19T12:00:00Z",
      "lastAttempt": "2026-12-27T12:00:00Z",
      "mfaCapable": true,
      "roles": []
    },
    "u13": {
      "displayName": "Noah Winther",
      "type": "user",
      "userPrincipalName": "noah.winther@havbrise.example",
      "jobTitle": "Sales Representative",
      "created": "2025-11-24T12:00:00Z",
      "lastSuccess": null,
      "lastAttempt": null,
      "mfaCapable": false,
      "roles": []
    },
    "u14": {
      "displayName": "Laura Bek",
      "type": "user",
      "userPrincipalName": "laura.bek@havbrise.example",
      "jobTitle": "Sales Representative",
      "created": "2026-12-20T12:00:00Z",
      "lastSuccess": null,
      "lastAttempt": null,
      "mfaCapable": false,
      "roles": []
    },
    "u19": {
      "displayName": "Magnus Toft",
      "type": "user",
      "userPrincipalName": "magnus.toft@havbrise.example",
      "jobTitle": "Customs Specialist",
      "created": "2021-05-19T12:00:00Z",
      "lastSuccess": null,
      "lastAttempt": "2026-11-14T12:00:00Z",
      "mfaCapable": true,
      "roles": []
    },
    "u21": {
      "displayName": "Mikkel Juhl",
      "type": "user",
      "userPrincipalName": "mikkel.juhl@havbrise.example",
      "jobTitle": "Driver",
      "created": "2026-01-13T12:00:00Z",
      "lastSuccess": "2026-12-09T12:00:00Z",
      "lastAttempt": "2026-12-09T12:00:00Z",
      "mfaCapable": false,
      "roles": []
    },
    "u25": {
      "displayName": "Oscar Lund",
      "type": "user",
      "userPrincipalName": "oscar.lund@havbrise.example",
      "jobTitle": "Parental leave cover",
      "created": "2026-05-03T12:00:00Z",
      "lastSuccess": "2026-12-24T12:00:00Z",
      "lastAttempt": "2026-12-24T12:00:00Z",
      "mfaCapable": null,
      "roles": []
    },
    "u27": {
      "displayName": "Break Glass 01",
      "type": "user",
      "userPrincipalName": "breakglass01@havbrise.example",
      "jobTitle": "Emergency access",
      "created": "2022-01-24T12:00:00Z",
      "lastSuccess": "2026-11-29T12:00:00Z",
      "lastAttempt": "2026-11-29T12:00:00Z",
      "mfaCapable": true,
      "roles": [
        {
          "role": "Global Administrator",
          "type": "Assigned",
          "ends": null
        }
      ]
    }
  },
  "findings": [
    {
      "check": "PermanentAdmin",
      "category": "Permanent",
      "principalId": "u27",
      "severity": "High",
      "reason": "Global Administrator is always active and never expires",
      "suggestedAction": "Make the role eligible through PIM, or set an end date"
    },
    {
      "check": "PermanentAdmin",
      "category": "Permanent",
      "principalId": "u04",
      "severity": "High",
      "reason": "Global Administrator is always active and never expires",
      "suggestedAction": "Make the role eligible through PIM, or set an end date"
    },
    {
      "check": "PermanentAdmin",
      "category": "Permanent",
      "principalId": "u03",
      "severity": "Medium",
      "reason": "Exchange Administrator is always active and never expires",
      "suggestedAction": "Make the role eligible through PIM, or set an end date"
    },
    {
      "check": "PermanentAdmin",
      "category": "Permanent",
      "principalId": "u03",
      "severity": "Medium",
      "reason": "SharePoint Administrator is always active and never expires",
      "suggestedAction": "Make the role eligible through PIM, or set an end date"
    },
    {
      "check": "PermanentAdmin",
      "category": "Permanent",
      "principalId": "g01",
      "severity": "Medium",
      "reason": "Helpdesk Administrator is always active and never expires",
      "suggestedAction": "Make the group eligible through PIM, and check who is in it"
    },
    {
      "check": "PermanentAdmin",
      "category": "Permanent",
      "principalId": "s01",
      "severity": "Low",
      "reason": "Directory Readers is always active and never expires",
      "suggestedAction": "Confirm the app still needs to read the directory"
    },
    {
      "check": "StaleAccount",
      "category": "Stale",
      "principalId": "u04",
      "severity": "High",
      "reason": "Last successful sign-in was 214 days ago",
      "suggestedAction": "Ask the manager if the account is needed, or disable it"
    },
    {
      "check": "MissingMfa",
      "category": "MissingMfa",
      "principalId": "u04",
      "severity": "High",
      "reason": "No MFA method registered",
      "suggestedAction": "Have the user register MFA at the next sign-in"
    },
    {
      "check": "MissingMfa",
      "category": "MissingMfa",
      "principalId": "u06",
      "severity": "Medium",
      "reason": "No MFA method registered",
      "suggestedAction": "Have the user register MFA at the next sign-in"
    },
    {
      "check": "MissingMfa",
      "category": "MissingMfa",
      "principalId": "u08",
      "severity": "Medium",
      "reason": "Registered an MFA method that the policy does not allow",
      "suggestedAction": "Help the user register an allowed method",
      "reportOnly": true
    },
    {
      "check": "StaleAccount",
      "category": "Stale",
      "principalId": "u09",
      "severity": "Medium",
      "reason": "Last successful sign-in was 90 days ago",
      "suggestedAction": "Ask the manager if the account is needed, or disable it"
    },
    {
      "check": "StaleAccount",
      "category": "Stale",
      "principalId": "u11",
      "severity": "Medium",
      "reason": "Last successful sign-in was 132 days ago. A later attempt, 2 days ago, failed",
      "suggestedAction": "Find out who tried to sign in, then disable the account if nobody needs it"
    },
    {
      "check": "StaleAccount",
      "category": "NeverSignedIn",
      "principalId": "u13",
      "severity": "Medium",
      "reason": "Never signed in since it was created 400 days ago",
      "suggestedAction": "Confirm the account is needed, or disable it"
    },
    {
      "check": "MissingMfa",
      "category": "MissingMfa",
      "principalId": "u13",
      "severity": "Medium",
      "reason": "No MFA method registered",
      "suggestedAction": "Have the user register MFA at the next sign-in"
    },
    {
      "check": "MissingMfa",
      "category": "MissingMfa",
      "principalId": "u14",
      "severity": "Medium",
      "reason": "No MFA method registered",
      "suggestedAction": "Have the user register MFA at the next sign-in"
    },
    {
      "check": "StaleAccount",
      "category": "NoSuccessRecorded",
      "principalId": "u19",
      "severity": "Medium",
      "reason": "No successful sign-in on record. The last attempt was 45 days ago",
      "suggestedAction": "Check with the user before you disable it. Older successes may not be recorded"
    },
    {
      "check": "MissingMfa",
      "category": "MissingMfa",
      "principalId": "u21",
      "severity": "Medium",
      "reason": "No MFA method registered",
      "suggestedAction": "Have the user register MFA at the next sign-in"
    },
    {
      "check": "MissingMfa",
      "category": "MfaUnknown",
      "principalId": "u25",
      "severity": "Medium",
      "reason": "No MFA registration record, so the status is unknown",
      "suggestedAction": "Check the account by hand in the Entra admin center",
      "reportOnly": true
    }
  ],
  "exceptions": [
    {
      "principalId": "u27",
      "reason": "Emergency access account, reviewed every quarter"
    }
  ]
};
