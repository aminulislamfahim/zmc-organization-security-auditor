# Reporting formats

The auditor creates both JSON and CSV outputs. CSV files can be opened in Microsoft Excel or imported into Google Sheets.

## Per-repository output

Each selected module directory contains:

- `report.json` — structured module report.
- `report.csv` — spreadsheet-friendly rows for the module report. Each finding is a row. If there are no findings, the CSV still contains a status row so the module result is visible. Module-specific metadata that does not fit the common columns is stored in `additional_details` as JSON text.

Each repository directory also contains `summary.json` and `summary.csv` with module execution status and finding counts.

## Consolidated output

- `all-findings.json` and `all-findings.csv` — normalized findings across selected repositories and modules.
- `combined-pnpm-audit.csv`, `combined-gitleaks-audit.csv`, `combined-nodejs-audit.csv`, and `combined-nextjs-audit.csv` — module-specific consolidated findings.
- `module-status.csv` — execution status and finding counts for each repository/module combination.
- `organization-summary.json` — organization-level summary.
- `security-audit-report.html` — static overview.

Gitleaks findings in the normalized report are redacted. Do not share raw reports or audit exports publicly without reviewing them for sensitive information.
