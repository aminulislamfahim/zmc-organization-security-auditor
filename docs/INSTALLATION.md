# Beginner Installation Guide

This project can be reused by an authorized employee for their own employer's GitHub organization. The organization name is entered when the program runs; it is not hardcoded in the script.

## 1. Permission and access first

Before installing or scanning:

1. Ask your manager, security lead or GitHub organization owner for permission to perform the audit.
2. Confirm the exact GitHub organization name.
3. Confirm that your own GitHub account is allowed to read the repositories you need to assess.
4. Ask whether your employer has rules for storing and sharing security reports. Gitleaks raw reports may contain sensitive credentials.

Do not scan an organization merely because its repositories are visible to you.

## 2. Supported environment

The main script is written for PowerShell 7 (`pwsh`). The older Windows PowerShell 5.1 (`powershell`) is not the command shown in this guide.

### Required

- PowerShell 7: https://learn.microsoft.com/powershell/scripting/install/installing-powershell
- Git: https://git-scm.com/downloads
- GitHub CLI: https://cli.github.com/

### Optional, based on selected audits

- Gitleaks for the Gitleaks module: https://github.com/gitleaks/gitleaks#installing
- Node.js and pnpm for the pnpm module: https://nodejs.org/en/download and https://pnpm.io/installation

The Node.js and Next.js modules in this version inspect files in the repository. They do not require a local Node.js or Next.js installation. The pnpm module requires pnpm. Gitleaks requires the Gitleaks executable.

## 3. Install on Windows

1. Install PowerShell 7 from the official Microsoft page.
2. Install Git for Windows from the official Git page.
3. Install GitHub CLI from the official GitHub CLI page.
4. If you will run Gitleaks, install it using its official instructions.
5. If you will run pnpm audit, install Node.js and then pnpm using their official instructions.
6. Close and reopen PowerShell 7.

Check installed commands:

```powershell
pwsh --version
git --version
gh --version
gitleaks version
node --version
pnpm --version
```

A missing optional tool is expected if you do not intend to use its module.

## 4. Authenticate to GitHub

```powershell
gh auth login
gh auth status
```

Complete the browser-based sign-in with your employer-approved GitHub account. The account needs read access to the organization and repositories selected for the audit. Organization SSO or access policies may require administrator approval.

## 5. Download the project

**Beginner option:** On the project's GitHub page, choose **Code → Download ZIP**, extract the ZIP, and open PowerShell 7 in the extracted project folder.

**Git option:**

```powershell
git clone https://github.com/YOUR-ACCOUNT-OR-ORG/zmc-organization-security-auditor.git
cd zmc-organization-security-auditor
```

Replace the example account or organization with the location where this project is hosted.

## 6. Check prerequisites

From the project root:

```powershell
pwsh ./scripts/Invoke-ZmcAudit.ps1 -CheckOnly
gh auth status
```

The first command checks for required `gh` and `git` commands and reports optional tools. It does not check repository access or run an audit. The second command checks GitHub CLI authentication.

## 7. Run

```powershell
pwsh ./scripts/Invoke-ZmcAudit.ps1
```

Enter the organization name when asked. Choose active, archived or both; select repositories; choose audit modules separately for each repository; then review and confirm the plan.

Optional parameters:

```powershell
# Provide the organization without the first prompt
pwsh ./scripts/Invoke-ZmcAudit.ps1 -Organization "YOUR-ORG"

# Change the report location
pwsh ./scripts/Invoke-ZmcAudit.ps1 -OutputDirectory "C:\Security\Audit-Results"

# Audit production dependencies only in pnpm
pwsh ./scripts/Invoke-ZmcAudit.ps1 -PnpmProductionOnly
```

## 8. Output and sensitive data

The default output folder is `zmc-full-audit` on the current user's Desktop. It contains repository working copies, individual module reports and consolidated reports. Raw Gitleaks output may contain unredacted secrets. Store the output only in an employer-approved, access-controlled location. Never commit the output folder to GitHub.

## 9. Troubleshooting

- If `pwsh` is not recognized, install PowerShell 7 and reopen the terminal.
- If `gh` or `git` is not recognized, install the missing program and reopen the terminal.
- If GitHub sign-in fails, rerun `gh auth login` and check `gh auth status`.
- If a repository cannot be cloned, check your read permission, network connection and any organization SSO requirement.
- If pnpm is selected but unavailable, install Node.js and pnpm. This version only audits repositories containing `pnpm-lock.yaml`.
- If Gitleaks is selected but unavailable, install Gitleaks and check `gitleaks version`.
- A `failed` result is not a pass. Resolve the error and rerun the audit.
- A `not_applicable` result means the module did not find the files it needs; it is not a clean security result.

If Windows blocks script execution, use this temporary setting in the current PowerShell window only, then rerun the command:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```

## 10. Scope limitations

This tool is an initial static auditing aid. The Node.js and Next.js checks are limited file/configuration inspections. They are not complete vulnerability scanners or penetration tests. Review `README.md` and `docs/AUDIT-MODULES.md` for module-specific limitations.
