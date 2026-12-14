# Audit modules

## pnpm
Runs `pnpm audit --json` in each directory containing `pnpm-lock.yaml`. It supports multiple lockfiles in one repository. It does not install `node_modules`. A repository with `package.json` but no pnpm lockfile is marked `not_applicable` rather than creating an inferred dependency graph. Findings include advisory fields supplied by pnpm; field availability varies by pnpm version.

## Gitleaks
Runs a Git history scan against the local mirror. Raw JSON is retained for evidence. Normalized findings redact `Secret` and `Match` values. Treat every potential finding as confidential until validated.

## Node.js
Inspects `.nvmrc`, `.node-version`, `package.json` `engines.node`, and Dockerfile `FROM node:` declarations. Reports declared versions and review items for old/EOL version families. It does not execute application code or prove runtime exploitability.

## Next.js
Detects the `next` dependency, version declarations, router indicators and selected security-related configuration patterns in Next config files. It emits review findings, not definitive vulnerability claims. Run pnpm audit for dependency advisories.

## Severity
The framework preserves tool-provided severity. Static heuristic checks use `info` or `review_required`; they do not invent CVSS scores.
