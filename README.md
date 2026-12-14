# Organization Security Auditor

A beginner-friendly, interactive PowerShell tool for running selected security checks against GitHub repositories belonging to an organization.

You do **not** need to edit the script to use it for a different employer or GitHub organization. When you start the program, it asks which organization you are authorized to assess. The organization name is not fixed to ZMC.

> **Use only with permission.** Before scanning, obtain approval from your employer or the organization owner. Your GitHub account must have access to every repository you choose. Audit output—especially raw Gitleaks output—may contain sensitive information. Keep it private and never upload report folders to this GitHub project.

## 1. What this tool does

The program:

1. Checks that required command-line tools are installed.
2. Asks for a GitHub organization name (unless you provide it when starting the script).
3. Lists repositories your signed-in GitHub account can see in that organization.
4. Lets you include active repositories, archived repositories, or both.
5. Lets you select all repositories, filter the list, or choose repositories by number.
6. Asks which audit modules to run for **each repository**.
7. Shows and saves an audit plan before asking you to confirm.
8. Clones selected repositories into a local working folder, runs selected checks and creates reports.

You can run more than one module against a repository. You can also choose different modules for different repositories.

## 2. What the four audit modules check

| Module | What it currently checks | What it does not mean |
|---|---|---|
| **pnpm** | Runs `pnpm audit --json` from each discovered `pnpm-lock.yaml` directory. It records dependency advisories returned by the configured npm registry. | It does not install `node_modules`. It does not create a lockfile if none exists. A repository without a pnpm lockfile is marked `not_applicable`; it is not proof that the project has no vulnerable dependencies. |
| **Gitleaks** | Runs Gitleaks against the local Git checkout and writes its native JSON report. A normalized report redacts the `Secret` and `Match` values. | A finding is a possible secret exposure, not proof that the credential is still valid. The raw report may contain secret material. Confirm and rotate/revoke exposed credentials using your employer's process. |
| **Node.js** | Reads `.nvmrc`, `.node-version`, `package.json` declarations (`engines.node` and `packageManager`) and Node.js Docker image declarations. It flags a limited set of older major versions for review. | This is a static declaration check, not a complete Node.js vulnerability scan or a live end-of-life lookup. Verify lifecycle status against the official Node.js release schedule. |
| **Next.js** | Looks for a Next.js dependency in `package.json`, identifies common App Router/Pages Router folders, and checks selected patterns in `next.config.*`. | These are basic static checks, not a full Next.js security assessment. It does not prove exploitability and does not replace dependency auditing or application testing. |

**Important:** The current implementation only discovers pnpm lockfiles for the pnpm module. It does not automatically generate lockfiles for npm/yarn projects. The Node.js and Next.js modules inspect repository files; they do not require you to install the project's dependencies.

## 3. Before you begin

This guide uses **Windows 10/11** and PowerShell 7. The project script requires PowerShell 7 (`pwsh`), not the older built-in Windows PowerShell 5.1 (`powershell`).

You need:

- A Windows computer where you are allowed to install developer tools.
- Internet access.
- A GitHub account that has been granted access to the target organization and repositories.
- Permission from the organization to perform the audit.

### Required tools

| Tool | Why it is needed | Official installation page |
|---|---|---|
| PowerShell 7 | Runs the audit program | [Install PowerShell](https://learn.microsoft.com/powershell/scripting/install/installing-powershell) |
| Git | Downloads repository files and Git history | [Install Git](https://git-scm.com/downloads) |
| GitHub CLI (`gh`) | Signs in to GitHub and lists/clones organization repositories | [Install GitHub CLI](https://cli.github.com/) |

### Optional tools (install for the modules you plan to use)

| Tool | Needed for |
|---|---|
| Gitleaks | Gitleaks module only — [Installation guide](https://github.com/gitleaks/gitleaks#installing) |
| Node.js and pnpm | pnpm module — [Node.js](https://nodejs.org/en/download) and [pnpm installation](https://pnpm.io/installation) |

The Node.js audit module in this version reads project files and does not require Node.js to be installed on your computer. The Next.js module also reads project files and does not require Next.js to be installed locally. You may still install Node.js if it is part of your normal development environment.

## 4. Install and prepare the tools (beginner steps)

### Step 1 — Install PowerShell 7

1. Open the official [PowerShell installation page](https://learn.microsoft.com/powershell/scripting/install/installing-powershell).
2. Follow the Windows installation instructions.
3. Open the newly installed **PowerShell 7** application. Its command is `pwsh`.

### Step 2 — Install Git

1. Download Git for Windows from [git-scm.com](https://git-scm.com/downloads).
2. Run the installer. The default installation choices are suitable for most users.
3. Finish the installation.

### Step 3 — Install GitHub CLI

1. Open [cli.github.com](https://cli.github.com/) and follow the Windows installation instructions.
2. Finish the installation.

### Step 4 — Install audit tools

Install Gitleaks if you want to run the Gitleaks module. Follow the official [Gitleaks installation guide](https://github.com/gitleaks/gitleaks#installing).

Install Node.js and pnpm if you want to run the pnpm module. Install a supported Node.js release from [nodejs.org](https://nodejs.org/en/download), then follow the official [pnpm installation guide](https://pnpm.io/installation). Do not assume that pnpm is installed just because Node.js is installed.

### Step 5 — Close and reopen PowerShell

This refreshes the terminal's command search path after installing tools.

### Step 6 — Check that the commands are available

Run these commands one at a time. Some optional commands may not be installed yet:

```powershell
pwsh --version
git --version
gh --version
gitleaks version
node --version
pnpm --version
```

If a command is not recognized, install that tool and reopen PowerShell. `gitleaks`, `node` and `pnpm` are optional unless you select the module that needs them.

## 5. Sign in to GitHub

The program uses GitHub CLI authentication. It does not ask you to paste a personal access token into the script.

1. In PowerShell, run:

```powershell
gh auth login
```

2. Follow the prompts. For a typical work account, choose **GitHub.com**, **HTTPS**, and sign in through your browser when offered.
3. Complete the browser sign-in using the GitHub account your employer authorized.
4. Check the sign-in:

```powershell
gh auth status
```

5. Confirm with your organization's GitHub administrator that your account can read the repositories you need to assess. If your organization uses SAML SSO or other access restrictions, your administrator may need to approve or authorize access.

Do not use a colleague's account or a token that was not issued to you.

## 6. Get this project onto your computer

Choose **one** method.

### Option A — Download ZIP (easiest for beginners)

1. Open this project's GitHub page.
2. Select **Code → Download ZIP**.
3. Find the ZIP file in your Downloads folder.
4. Right-click it and choose **Extract All**.
5. Open the extracted project folder.
6. In File Explorer, click the address bar, type `pwsh`, and press Enter. This opens PowerShell in that folder.

### Option B — Clone with Git

Replace `YOUR-GITHUB-USERNAME-OR-ORG` with the account or organization where this project is hosted:

```powershell
git clone https://github.com/YOUR-GITHUB-USERNAME-OR-ORG/zmc-organization-security-auditor.git
cd zmc-organization-security-auditor
```

If this project is private, your GitHub account must also have permission to read this project repository.

## 7. Run the preflight check

From the project folder, run:

```powershell
pwsh ./scripts/Invoke-ZmcAudit.ps1 -CheckOnly
```

This checks for the required `gh` and `git` commands and displays whether optional tools (`pnpm`, `gitleaks`, and `node`) are available. It does **not** scan repositories and does **not** verify that your GitHub account can access the target organization.

If the check says `gh` or `git` is missing, install the missing tool, reopen PowerShell and run the check again. If Gitleaks or pnpm is missing, install it before selecting the corresponding audit module.

Then check GitHub sign-in separately:

```powershell
gh auth status
```

## 8. Start an organization audit

Run this from the project folder:

```powershell
pwsh ./scripts/Invoke-ZmcAudit.ps1
```

The program will guide you through the following prompts.

### Prompt 1 — Organization name

Enter the GitHub organization name, not the full URL. For example, if the organization's GitHub page is `https://github.com/example-company`, enter:

```text
example-company
```

Use your employer's actual organization name only when you have permission to scan it. The example above is not a real target recommendation.

### Prompt 2 — Archived repository scope

Choose one:

- `A` — active repositories only.
- `C` — archived repositories only.
- `B` — both active and archived repositories (default).

An archived repository is read-only on GitHub. It may still contain old vulnerable dependencies or exposed secrets, so archived status does not automatically make it safe.

### Prompt 3 — Repository selection

Choose one:

- `1` — all repositories in the archive scope you selected.
- `2` — filter repositories by text matching repository name, language, visibility or archive status.
- `3` — display a numbered list and enter the repository numbers you want.

The inventory only includes repositories visible to the GitHub account you authenticated with. A repository missing from the list may be outside your account's permissions or beyond the listing limit.

### Prompt 4 — Audit modules for each repository

For every selected repository, choose one or more module numbers separated by commas:

```text
1 = pnpm
2 = Gitleaks
3 = Node.js
4 = Next.js
A = all four modules
N = none for this repository
```

Examples:

- Enter `1,2,3,4` to run all modules.
- Enter `1,2` to run pnpm and Gitleaks only.
- Enter `2` to run Gitleaks only.
- Enter `N` to skip that repository.

The program asks this separately for each repository. For example, you can run all four modules on a frontend repository and only Gitleaks on an infrastructure repository.

### Prompt 5 — Review and confirm

The program saves an audit plan and displays the selected repositories and modules. Read it carefully. Enter `y` only if the organization, repositories and modules are correct. Any other response cancels execution; the plan remains saved.

## 9. Where the reports are saved

By default, reports are written to a folder named `zmc-full-audit` on your Windows Desktop. The output contains organization inventory, the selected plan, repository-level results and consolidated results.

```text
Desktop/
└── zmc-full-audit/
    ├── organization-inventory.json
    ├── selected-audit-plan.json
    ├── workspace/                 # Local repository working copies
    ├── repositories/
    │   └── ORGANIZATION_REPOSITORY/
    │       ├── pnpm/report.json
    │       ├── gitleaks/report.json
    │       ├── gitleaks/raw-gitleaks.json
    │       ├── nodejs/report.json
    │       ├── nextjs/report.json
    │       └── summary.json
    └── consolidated/
        ├── organization-summary.json
        ├── all-findings.json
        ├── combined-pnpm-audit.json
        ├── combined-pnpm-audit.csv
        ├── combined-gitleaks-audit.json
        ├── combined-gitleaks-report.csv
        ├── combined-nodejs-audit.json
        ├── combined-nextjs-audit.json
        ├── module-status.csv
        └── security-audit-report.html
```

Only folders for modules that were selected will exist for a given repository. The raw Gitleaks report may contain unredacted secrets. Keep the entire output folder in an approved, access-controlled location. Do not commit it to GitHub or send it through unapproved channels.

To choose another output location:

```powershell
pwsh ./scripts/Invoke-ZmcAudit.ps1 -OutputDirectory "C:\Security\Audit-Results"
```

To provide the organization name without the first prompt:

```powershell
pwsh ./scripts/Invoke-ZmcAudit.ps1 -Organization "example-company"
```

To audit production dependencies only with pnpm:

```powershell
pwsh ./scripts/Invoke-ZmcAudit.ps1 -PnpmProductionOnly
```

You can combine parameters:

```powershell
pwsh ./scripts/Invoke-ZmcAudit.ps1 -Organization "example-company" -OutputDirectory "C:\Security\Audit-Results" -PnpmProductionOnly
```

## 10. Common beginner problems

| Problem | What to do |
|---|---|
| `pwsh` is not recognized | Install PowerShell 7, close the terminal and open PowerShell 7 again. |
| `gh` is not recognized | Install GitHub CLI, reopen PowerShell and run `gh --version`. |
| GitHub authentication fails | Run `gh auth login`, finish browser sign-in, then run `gh auth status`. |
| Organization inventory is empty or incomplete | Check the spelling of the organization name and ask the GitHub administrator whether your account can view its repositories. |
| Repository clone fails | Check network access and repository read permission. Ask the administrator about SSO or organization access restrictions. |
| Gitleaks module fails | Install Gitleaks and verify with `gitleaks version`. |
| pnpm module fails | Install Node.js and pnpm, verify `node --version` and `pnpm --version`, and check that the repository has a pnpm lockfile. |
| pnpm says no lockfile / module is not applicable | This version audits `pnpm-lock.yaml` files only. It does not convert npm or Yarn lockfiles. |
| A report says `failed` | Treat it as an unsuccessful check, not a clean result. Review the error message and tool availability, correct the issue, and rerun. |
| A module says `not_applicable` | The required project files were not detected for that module. This does not mean the repository passed that check. |

If Windows blocks a script because of the current process execution policy, you can allow scripts for **this PowerShell window only** and rerun the command:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```

This setting ends when you close that PowerShell window. Do not change the machine-wide execution policy just to run this project.

## 11. Important safety and operational notes

- Run scans only with written or otherwise documented authorization.
- Use your own approved GitHub account with the minimum repository access required.
- The program clones selected repositories locally. Make sure your computer has enough disk space and is protected by your employer's endpoint security controls.
- The program does not run the audited application's build scripts as part of these checks, but treat repository content as untrusted data.
- Raw Gitleaks output may include credentials. Restrict access, avoid sharing raw files, and follow your incident-response process for confirmed exposures.
- Do not commit audit reports, local tokens, private keys or credentials to this project.
- Review findings with the responsible engineering team. Do not automatically change dependencies or rewrite repository files based solely on these reports.
- A completed scan is not a certification that a repository or organization is secure.

## 12. Documentation and help

- [Installation notes](docs/INSTALLATION.md)
- [Workflow diagram](docs/WORKFLOW.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Audit module details](docs/AUDIT-MODULES.md)
- [Report formats](docs/REPORTING-FORMATS.md)
- [Security guidance](docs/SECURITY.md)
- [How to contribute](CONTRIBUTING.md)

## License

MIT. See [LICENSE](LICENSE).
