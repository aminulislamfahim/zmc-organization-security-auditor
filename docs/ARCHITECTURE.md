# Architecture

```mermaid
flowchart TB
  CLI[Interactive PowerShell CLI] --> ORG[Organization inventory]
  ORG --> SELECT[Repository selector]
  SELECT --> PLAN[Per-repository audit plan]
  PLAN --> ENGINE[Audit orchestrator]
  ENGINE --> PNPM[pnpm module]
  ENGINE --> GL[Gitleaks module]
  ENGINE --> NODE[Node.js module]
  ENGINE --> NEXT[Next.js module]
  PNPM --> NORMALIZE[Result normalization]
  GL --> NORMALIZE
  NODE --> NORMALIZE
  NEXT --> NORMALIZE
  NORMALIZE --> REPO[Repository JSON reports]
  NORMALIZE --> CONS[Consolidated JSON / CSV / HTML]
```

## Data flow

1. GitHub CLI obtains repository metadata using the current authenticated identity.
2. The operator filters and selects repositories and configures module choices.
3. Git mirrors are created or updated in a local workspace. Auditors inspect repository content without pushing changes.
4. Each module writes a raw result where applicable and a normalized JSON result.
5. The reporting layer aggregates findings while preserving repository and module provenance.

## Trust boundaries

- GitHub API and repository content are untrusted input.
- Audit output may contain sensitive data, especially raw secret-scan output.
- npm registry responses and advisory metadata are external data.
- No repository scripts are intentionally executed by this framework.
