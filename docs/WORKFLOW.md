# Workflow

```mermaid
flowchart TD
  A([Start]) --> B[Preflight: gh, git, pwsh]
  B --> C{Required tools available?}
  C -- No --> D[Show missing tools and stop]
  C -- Yes --> E[Select GitHub organization]
  E --> F[Fetch repository inventory]
  F --> G[Review visibility, archive, language, branch]
  G --> H{Select repositories}
  H --> I[All repositories]
  H --> J[Filter repositories]
  H --> K[Hand-pick repositories]
  I --> L[Configure audits per repository]
  J --> L
  K --> L
  L --> M[Select pnpm, Gitleaks, Node.js, Next.js]
  M --> N{More repositories?}
  N -- Yes --> L
  N -- No --> O[Review complete audit plan]
  O --> P{Confirm execution?}
  P -- No --> L
  P -- Yes --> Q[Prepare temporary local mirrors]
  Q --> R[Run selected modules]
  R --> S[Validate and normalize results]
  S --> T[Write per-repository JSON]
  T --> U[Generate combined JSON, CSV, HTML]
  U --> V([Complete])
```

## Per-repository configuration

Each repository receives its own module list. Example: `web-frontend` may run all four modules, while `api-service` runs pnpm, Gitleaks and Node.js only. The plan is written to `selected-audit-plan.json` before execution.
