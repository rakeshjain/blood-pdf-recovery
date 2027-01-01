# Tasks: Port crypto.py and pdf.py to Blood

- [x] Initialize Blood package (`package.blood`) and check `blood map --sig '*hash*'` and `blood map --sig '*crypto*'`
- [x] Confirm `std.crypto.md5` is built in to `std`; implement RC4 module (`rc4.blood`)
- [x] Port `src/pdf_recovery/pdf.py` to `pdf.blood` (parse `/Encrypt` dict: `/O`, `/U`, `/P`, `/ID`, revision, key length)
- [x] Port `src/pdf_recovery/crypto.py` to `crypto.blood` (ISO 32000-1 Algorithm 2/4/5 key derivation and `/U` verification)
- [x] Port `tests/test_crypto.py` test cases to `crypto_tests.blood` (including RFC test vectors and `pypdf`-generated encrypted PDF fixtures)
- [x] Verify all tests pass with `blood test` and check with `blood lint`

## Phase 2: Pattern
- [x] Port `src/pdf_recovery/pattern.py` to `pattern.blood`
- [x] Port `tests/test_pattern.py` to `pattern_tests.blood`
- [x] Verify pattern tests pass with `blood check`, `blood test`, and `blood lint`

## Phase 3: Search
- [x] Port `src/pdf_recovery/search.py` to `search.blood` with structured concurrency (`std.tasks.for_n_unordered`) and `@derive(std.Json)` checkpointing
- [x] Port `tests/test_search.py` to `search_tests.blood`
- [x] Verify search tests pass with `blood check`, `blood test`, and `blood lint`

## Phase 4: CLI
- [x] Port `src/pdf_recovery/cli.py` to `cli.blood` with `pub fn main()` and full flag support
- [x] Set `entry: "blood_pdf_recovery.main"` in `package.blood`
- [x] Add `cli_tests.blood` covering flag parsing, stdout/stderr contract, exit codes, and checkpoint removal
- [x] Pass `blood check`, `blood test`, `blood lint`, and `blood build`

## Phase 5: Repository Excellence
- [x] Ignore `blood_pdf_recovery` and `files-to-process/` in `.gitignore`
- [x] Pin `toolchain: "0.0.28"` in `package.blood`
- [x] Validate `/R` (2 or 3), `/Length` (`8..=128`, multiple of `8`), and `parse_int` overflow in `pdf.blood`
- [x] Wire exact-order sequential checkpointing when `--checkpoint` is provided in `search.blood` and reuse `build_bar`
- [x] Remove unused `--dramatic` flag, route `--help` to `stdout`, respect `NO_COLOR`, and format `CliError` messages in `cli.blood`
- [x] Add edge-case tests in `crypto_tests.blood`, `search_tests.blood`, and `cli_tests.blood`
- [x] Add `README.md`, `docs/architecture.md`, `assets/wordmark.svg`, `SECURITY.md`, `CONTRIBUTING.md`, `CHANGELOG.md`, `.editorconfig`, and `.github/pull_request_template.md`
- [x] Replace real personal test fixtures with synthetic vectors (`QWRAB4291Q` / `QWRXXXXX1Q`)
- [x] Add MIT `LICENSE`, `.github/workflows/ci.yml` (SHA-256 verified Blood `0.0.28`), and remove stale `blood_pdf_recovery` binary
- [ ] Owner action: move `files-to-process/` outside the repo and run coordinated git history rewrite (`git filter-repo`) if purging prior commits from remote history

## Phase 6: Upgrade to Blood 0.0.30 & Setup Script
- [x] Upgrade `package.blood` toolchain pin from `0.0.28` to `0.0.30` via `blood rewrite --to 0.0.30 --from 0.0.28` (preview then `--apply`)
- [x] Add one-click setup script (`scripts/setup.sh`) checking/installing Clang/LLD and SHA-256 verified Blood `0.0.30`
- [x] Update `.github/workflows/ci.yml` with Blood `0.0.30`, verified SHA-256, and Clang/LLD 16+ check/install
- [x] Update `README.md`, `CONTRIBUTING.md`, `docs/architecture.md`, `SECURITY.md`, and add an entry to `CHANGELOG.md`
- [x] Verify with `blood --version`, `blood check`, `blood test`, `blood lint`, `blood build --release -o blood-pdf-recovery`, `./blood-pdf-recovery --help`, and `./scripts/setup.sh --check`
