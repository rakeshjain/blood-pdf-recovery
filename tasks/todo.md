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
