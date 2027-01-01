# Changelog

All notable changes are recorded from the repository's actual commit history. No tagged releases have been published yet.

## Unreleased

### Added
- One-click setup script ([`scripts/setup.sh`](scripts/setup.sh)) checking base tools, Clang/LLD version floors, and SHA-256 verified Blood `0.0.30`.
- Clang/LLD prerequisite and troubleshooting documentation in `README.md` and `CONTRIBUTING.md`.
- `package.blood` compiler version pin (`toolchain: "0.0.28"`).
- `PdfError.UnsupportedRevision` validation (explicitly accepts only ISO 32000-1 R2/R3), `/Length` validation (`8..=128`, multiple of `8`), and `i64` overflow protection in `parse_int`.
- `NO_COLOR` environment variable support in `cli.blood` (`Auto` color mode).
- Multi-line `--help` output routed to `stdout` and human-readable `CliError` messages on `stderr`.
- Repository documentation (`README.md`, `docs/architecture.md`, `SECURITY.md`, `CONTRIBUTING.md`, `CHANGELOG.md`, `LICENSE`, `assets/wordmark.svg`, `.editorconfig`, `.github/pull_request_template.md`, `.github/workflows/ci.yml`).
- Synthetic R2/R3 test fixtures replacing the initial real personal test vector.
- Edge-case tests for unsupported revisions, invalid `/Length`, `parse_int` overflow, `--help` stdout routing, `NO_COLOR`, checkpoint writes via `search()` and `run_cli()`.

### Changed
- Upgraded Blood toolchain pin from `0.0.28` to `0.0.30` and updated CI, `README.md`, `CONTRIBUTING.md`, `docs/architecture.md`, and `SECURITY.md`.
- Updated `.github/workflows/ci.yml` to verify and install Blood `0.0.30`, ensure Clang 16+ / `lld`, and validate `scripts/setup.sh`.
- `--checkpoint PATH` now routes to sequential exact-order checkpointing so progress is actually persisted and resumes never skip unchecked candidates.
- Removed duplicate progress-bar string building in `search.blood` by reusing `build_bar`.
- Updated `.gitignore` to ignore `blood_pdf_recovery` and `files-to-process/`.

### Removed
- Removed the unused `--dramatic` CLI flag (now rejected as an unknown flag).

## 0.1.0 (Initial Port — PR #1, `20c3907`)

- Ported PDF `/Encrypt` dictionary parser (`pdf.blood`), RC4 (`rc4.blood`), and ISO 32000-1 Algorithms 2/4/5 (`crypto.blood`) with unit tests (`crypto_tests.blood`).
- Ported pattern validation and mask enumeration (`pattern.blood`, `pattern_tests.blood`).
- Ported parallel search, JSON checkpoint helpers, and dynamic per-thread progress rows (`search.blood`, `search_tests.blood`).
- Ported CLI entry point (`cli.blood`, `cli_tests.blood`).
