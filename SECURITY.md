# Security Policy

## Scope and Authorized Use

`blood-pdf-recovery` is intended solely for recovering forgotten passwords on PDF files you own or are explicitly authorized to access. It performs offline verification against the PDF Standard Security Handler (ISO 32000-1 R2/R3) and does not contain network calls, telemetry, or privilege-escalation logic.

## Reporting a Vulnerability

This repository is currently **private** and has **no public security reporting route** configured (GitHub Private Vulnerability Reporting is not enabled on private repositories without GitHub Pro / public visibility).

If you discover a security or privacy issue:

1. Do **not** commit real PDFs, personal identifiers, or credentials to issues, pull requests, or test fixtures.
2. Report findings directly to the repository owner (`rakeshjain`) via a private channel outside public issue trackers.

## Data Hygiene Guidance

- Never commit real encrypted PDFs, personal identifiers (such as tax IDs or PAN numbers), or recovered passwords.
- Local working directories such as `files-to-process/` and compiled binaries (`blood-pdf-recovery`, `blood_pdf_recovery`) are ignored in [`.gitignore`](.gitignore).
- Checkpoint files (`--checkpoint PATH`) store only the numeric search index (`{"next_index": <u64>}`), never candidate or recovered passwords.
- Note that when a password is found, the CLI prints it to `stdout` and `stderr`; avoid running it in logged CI environments with real sensitive passwords.

## Known Security-Relevant Limitations

- `pdf.blood` reads the entire input PDF into memory (`std.sys.Fs.read`); very large untrusted files can consume proportional RAM.
- Input validation covers classic trailer `/Encrypt` dictionaries, `/R` (`2` or `3`), `/Length` (`8..=128`, multiple of `8`), and `i64` integer overflow in `parse_int`.
- Blood `0.0.30` notes that `std.crypto` remains early pre-alpha and unaudited; this tool is strictly for local offline recovery of legacy R2/R3 PDFs, not general-purpose cryptography.
- Automated dependency/secret scanning is not configured on the GitHub remote (`security_and_analysis` unavailable on this private repository plan).
