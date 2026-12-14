# Security policy and safe operation

- Only scan repositories for which you have explicit authorization.
- Use a least-privilege GitHub identity with read access only where possible.
- Store output on an encrypted, access-controlled disk.
- Treat raw Gitleaks reports as secret-bearing data. Never commit them.
- Redact secrets before sharing findings. Rotate/revoke confirmed exposed credentials.
- Do not run code from audited repositories as part of this workflow.
- Review the audit plan before confirming execution.
- Report false positives through an approved security process; do not silently suppress suspected exposures.

This framework is an assessment aid, not a guarantee that a repository is secure.
