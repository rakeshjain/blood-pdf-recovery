# Contributing

Thank you for contributing to `blood-pdf-recovery`.

## Prerequisites

- Blood toolchain `0.0.30` (pinned in [`package.blood`](package.blood))
- Native compiler & linker:
  - **x86_64 / Windows arm64:** Clang **16+** and `lld`
  - **Non-Windows arm64 (Linux arm64 / macOS arm64):** upstream Clang **18+** or Apple Clang **17+** (and `lld` on Linux)
- Git

Run [`scripts/setup.sh`](scripts/setup.sh) (`./scripts/setup.sh --check` to inspect only) to check prerequisites and install missing dependencies automatically. Manual install examples:

- **Ubuntu / Debian:** `sudo apt-get install clang lld` (on **Debian 12 arm64:** `sudo apt-get install clang-19 lld-19`)
- **Fedora:** `sudo dnf install clang lld`
- **Arch Linux:** `sudo pacman -S clang lld`
- **Amazon Linux 2023:** `sudo dnf install clang18 lld18` (default `clang` is 15.0.7; Blood auto-discovers `clang-18` / `ld.lld-18`)

If multiple Clang versions are installed, set `BLOOD_CC=/path/to/clang`. For older checkouts pinned before `0.0.30`, use `BLOOD_TOOLCHAIN=0.0.28` or `BLOOD_TOOLCHAIN=local`. Note that `blood test --engine vm` only runs pure tests (12/39 tests require native host effects).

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
