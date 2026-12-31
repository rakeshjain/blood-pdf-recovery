# Contributing

Thank you for contributing to `blood-pdf-recovery`.

## Prerequisites

- Blood toolchain `0.0.28` (pinned in [`package.blood`](package.blood))
- Git

## Local Development Workflow

1. Create a short-lived branch from `main` (never commit directly to `main`):
   - Features: `feat/<short-description>`
   - Bug fixes: `fix/<short-description>`
   - Chores / docs: `chore/<short-description>` or `docs/<short-description>`
2. Make focused, minimal changes following Blood conventions (`blood guide style`).
3. Keep functions concise (under 50 lines where practical) and write tests alongside behavior changes.
4. Run the local verification gate before pushing:

```bash
blood check
blood test
blood lint
blood build --release -o blood-pdf-recovery
```

5. Use [Conventional Commits](https://www.conventionalcommits.org/): `<type>(<scope>): <subject>` (imperative mood, <= 72 chars).
6. Open a pull request describing what changed, why, and the exact verification commands run.

## Test Fixtures and Privacy

- Use **synthetic** encrypted PDFs and passwords in tests.
- Never commit real personal PDFs, `files-to-process/`, credentials, or compiled binaries.

## Standing Agent Instructions

See [`AGENTS.md`](AGENTS.md) for concise Blood package instructions.
