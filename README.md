<p align="center">
  <img src="assets/wordmark.svg" alt="blood-pdf-recovery — Authorized ISO 32000-1 (R2/R3) PDF password recovery CLI in Blood" width="640">
</p>

Multi-threaded Blood CLI for recovering forgotten user passwords on **your own** ISO 32000-1 (Revision 2 / Revision 3) Standard Security Handler encrypted PDFs using fixed 10-character pattern masks.

> **Status:** Early development (`0.1.0`, Blood `0.0.30` pinned in [`package.blood`](package.blood)) · Private repository · [MIT License](LICENSE)

[Quick Start](#quick-start) · [Usage](#usage) · [Pattern Format](#pattern-and-mask-format) · [Architecture](docs/architecture.md) · [Limitations](#limitations) · [Security](SECURITY.md)

---

## Authorized Use

Use this tool **only** on PDF files you own or have explicit permission to recover. It performs offline brute-force search over a constrained password pattern and does not bypass PDF encryption weaknesses, DRM, or access controls.

## Features

- **Standard Security Handler support (ISO 32000-1 R2/R3):** Parses PDF `/Encrypt` dictionaries (`/O`, `/U`, `/P`, `/R`, `/Length`, trailer `/ID[0]`) and implements Algorithms 2, 4, and 5 using `std.crypto.md5` and a local RC4 implementation.
- **Explicit error reporting:** Rejects unencrypted PDFs, non-`/Standard` filters, unsupported revisions (anything other than `R=2` or `R=3`), invalid `/Length` values, and malformed integer overflows.
- **Pattern and mask enumeration:** Maps a 10-character structured search space (`1,188,137,600,000` candidates) or a masked subset (`X` = unknown) bijectively by index.
- **Parallel search with live progress:** Splits the search space evenly across worker threads via `std.tasks.for_n_unordered` with dynamic per-thread progress rows (`T0..T{n-1}` under `TOTAL`) when ANSI color is enabled and worker count is `<= 8`.
- **Exact-order JSON checkpointing:** Passing `--checkpoint PATH` runs sequentially in exact index order, writes periodic JSON checkpoints (`{"next_index": ...}`), resumes from the saved index, and deletes the checkpoint file once the password is found.
- **Clean CLI contracts:** Writes only the recovered password to `stdout`, progress and diagnostics to `stderr`, prints `--help` to `stdout`, respects `NO_COLOR`, and exits `0` on success/help or `1` otherwise.
- **Zero external package dependencies:** Built solely on Blood `std`.

## Prerequisites

- **Blood toolchain:** `0.0.30` (pinned in [`package.blood`](package.blood); verify with `blood --version`)
- **Native compiler & linker:**
  - **x86_64 / Windows arm64:** Clang **16+** and `lld`
  - **Non-Windows arm64 (Linux arm64 / macOS arm64):** upstream Clang **18+** or Apple Clang **17+** (and `lld` on Linux)

### One-Click Setup

Run [`scripts/setup.sh`](scripts/setup.sh) to check all prerequisites and install a compatible Clang/LLD plus SHA-256 verified Blood `0.0.30`:

```bash
# Check prerequisites without modifying the system
./scripts/setup.sh --check

# Interactive setup (checks and installs missing dependencies)
./scripts/setup.sh

# Non-interactive install
./scripts/setup.sh --yes
```

### Manual Clang/LLD Installation

- **Ubuntu / Debian:** `sudo apt-get install clang lld`
  - **Debian 12 (`bookworm`) arm64:** `sudo apt-get install clang-19 lld-19` (`clang-18` is not packaged in `bookworm` `main`)
- **Fedora:** `sudo dnf install clang lld`
- **Arch Linux:** `sudo pacman -S clang lld`
- **Amazon Linux 2023:** `sudo dnf install clang18 lld18` (AL2023's default `clang` is 15.0.7; Blood auto-discovers `clang-18` and `ld.lld-18`)
- **macOS arm64:** `xcode-select --install` (Apple Clang 17+) or `brew install llvm`

## Quick Start

```bash
# Typecheck, test, and lint
blood check
blood test
blood lint

# Build the release CLI binary
blood build --release -o blood-pdf-recovery

# Display help
./blood-pdf-recovery --help
```

## Usage

Verified output of `./blood-pdf-recovery --help`:

```text
blood-pdf-recovery - recover forgotten passwords for authorized R2/R3 PDFs

USAGE:
  blood-pdf-recovery <pdf> [OPTIONS]

OPTIONS:
  --mask MASK         10-char mask over [A-Z]{3}[ABCFGHLJPT][A-Z][0-9]{4}[A-Z] (X = unknown)
  -t, --threads N     Worker thread count for parallel search (default: auto)
  --checkpoint PATH   Save/resume JSON progress sequentially (exact index order)
  --no-checkpoint     Disable checkpointing (default)
  --color             Force ANSI color and multi-row progress
  --no-color          Disable ANSI color output (also respects NO_COLOR)
  -h, --help          Show this help message and exit

EXIT CODES:
  0  Password found (printed to stdout) or --help displayed
  1  Password not found, invalid arguments, or PDF error
```

### Examples

```bash
# Search a masked subset using 4 worker threads (synthetic example mask)
./blood-pdf-recovery ./protected.pdf --mask "ABCXA123XX" -t 4

# Save/resume progress sequentially across runs
./blood-pdf-recovery ./protected.pdf --mask "ABCXXXXX0Z" --checkpoint ./state.json

# Pipe only the recovered password to stdout without ANSI escape codes
./blood-pdf-recovery ./protected.pdf --mask "ABCXA123XX" --no-color
```

`--checkpoint` uses `state.json` containing a single JSON object (`{"next_index":260}`). On a match, the password is printed to `stdout` and the checkpoint file is removed.

## Pattern and Mask Format

Every candidate matches:

```text
^[A-Z]{3}[ABCFGHLJPT][A-Z][0-9]{4}[A-Z]$
```

| Positions (0-based) | Allowed Characters | Domain Size |
|---|---|---:|
| `0..2` | `A-Z` | 26 × 26 × 26 |
| `3` | `ABCFGHLJPT` | 10 |
| `4` | `A-Z` | 26 |
| `5..8` | `0-9` | 10,000 |
| `9` | `A-Z` | 26 |

Total full search space: **`1,188,137,600,000`** candidates. In `--mask`, literal characters fix a position and `X` leaves that position free across its domain.

## Troubleshooting

- **Multiple Clang versions installed / LLVM IR syntax errors** (`expected '{' in function body` / `expected top-level entity`): Ensure Clang 16+ (or 18+ upstream / Apple Clang 17+ on non-Windows arm64) is installed and pass `BLOOD_CC=/path/to/clang` if the wrong compiler is selected.
- **Working on an older checkout pinned before `0.0.30`:** Blood `0.0.30` raised `OLDEST_CHECKOUT_PIN` to `0.0.30`. Run commands with `BLOOD_TOOLCHAIN=0.0.28` (or `BLOOD_TOOLCHAIN=local`) on trusted older checkouts.
- **VM test engine limitation:** `blood test --engine vm` only runs pure tests (12/39 tests require native host effects and must run with the native engine via `blood test`).

## Verification

Latest local checks on Blood `0.0.30`:

| Command | Purpose | Result |
|---|---|---|
| `blood check` | Typecheck and ownership | `ok: check` |
| `blood test` | Unit and CLI tests (`MemFs`, `Stdio.Capture`, `Env.Test`) | `39 passed, 0 failed` |
| `blood lint` | Soundness, style, and dead-code lints | `0 lint findings` |
| `blood build --release -o blood-pdf-recovery` | Release binary build | `ok` |

## Limitations

- **Supported PDF encryption:** ISO 32000-1 Standard Security Handler **Revision 2 and Revision 3** only (`Length` must be a multiple of `8` between `8` and `128`). Revision 4/5/6 (AES / SHA-256 / crypt filters) are rejected with an explicit error.
- **Classic trailer parsing:** Reads the entire PDF file into memory and locates the last classic `trailer << ... >>` dictionary. PDF 1.5+ cross-reference streams without a classic trailer are not supported.
- **Fixed pattern domain:** Only searches candidates matching the 10-character pattern above; arbitrary wordlists or general masks are not implemented.
- **Checkpointing trades parallelism for exactness:** When `--checkpoint PATH` is provided, search runs single-threaded in index order so resuming never skips unchecked candidates. Without `--checkpoint`, search runs across worker threads (`1..=64`).
- **Reserved field:** `SearchOptions.chunk_size` is retained for compatibility and is not used by the slice-per-worker parallel engine.
- **CPU only:** No GPU acceleration.

## Documentation

- [Architecture & Module Walkthrough](docs/architecture.md)
- [Contributing & Local Workflow](CONTRIBUTING.md)
- [Security Policy](SECURITY.md)
- [Changelog](CHANGELOG.md)
- [Agent Instructions](AGENTS.md)

## License and Support

Licensed under the [MIT License](LICENSE). This repository is currently **private**. For issues or questions, contact the repository maintainer directly.
