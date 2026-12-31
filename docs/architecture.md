# Architecture

`blood-pdf-recovery` is a single Blood package (`blood_pdf_recovery`, version `0.1.0`, zero external dependencies) that compiles to a standalone CLI binary (`blood-pdf-recovery`).

## Module Map

| File | Responsibility |
|---|---|
| [`package.blood`](../package.blood) | Package metadata, compiler pin (`toolchain: "0.0.28"`), and entry point (`blood_pdf_recovery.main`) |
| [`lib.blood`](../lib.blood) | Namespace declaration (`blood_pdf_recovery`) |
| [`cli.blood`](../cli.blood) | Argument parsing (`parse_args`), `NO_COLOR` / TTY color resolution, error formatting, `--help` stdout text, and `run_cli` / `main` |
| [`pdf.blood`](../pdf.blood) | Classic PDF tokenizer and `/Encrypt` dictionary parser (`parse_encryption_dict`, `read_encryption_dict`) |
| [`rc4.blood`](../rc4.blood) | Pure Blood RC4 (ARC4) symmetric stream cipher |
| [`crypto.blood`](../crypto.blood) | ISO 32000-1 Algorithms 2, 4, and 5 (`pad_to_32`, `derive_key`, `compute_user_password_value`, `verify_user_password`) |
| [`pattern.blood`](../pattern.blood) | Bijective candidate index math (`index_to_candidate`) and `MaskedPattern` enumeration |
| [`search.blood`](../search.blood) | Parallel slice-per-worker search (`search_parallel`), sequential exact-order checkpointing (`search_with_checkpoints`), JSON checkpoint I/O, and ANSI progress rendering |
| `*_tests.blood` | Unit and `MemFs` / `Stdio.Capture` / `Env.Test` integration tests |

## Data Flow

```mermaid
flowchart LR
    CLI["cli.blood (parse_args / run_cli)"] --> PDF["pdf.blood (read_encryption_dict)"]
    CLI --> PAT["pattern.blood (MaskedPattern.new)"]
    CLI --> SRCH["search.blood (search)"]
    SRCH -->|"checkpoint_path = None"| PAR["search_parallel (for_n_unordered)"]
    SRCH -->|"checkpoint_path = Some"| SEQ["search_with_checkpoints (exact index)"]
    SEQ <--> CP["JSON Checkpoint File"]
    PAR --> VER["crypto.blood (verify_user_password)"]
    SEQ --> VER
    VER --> MD5["std.crypto.md5"]
    VER --> RC4["rc4.blood (rc4)"]
    PAR --> OUT["stderr live progress / stdout password"]
    SEQ --> OUT
```

## Entry Points and Effect Boundaries

- `main()` provides `std.sys.Host` and `std.tasks.PoolTasks`, reads `std.os.args()`, and delegates to `run_cli`.
- `run_cli(args)` requires `std.tasks.Tasks`, `std.sys.Fs`, `std.sys.Clock`, `std.sys.Stdio`, and `std.sys.Env`, allowing deterministic in-memory testing with `MemFs`, `Clock.Fixed`, `Stdio.Capture`, and `Env.Test` / `Env.Empty`.
- `parse_encryption_dict(data)` and `verify_user_password(...)` are pure functions operating on byte slices.

## Design Decisions and Tradeoffs

- **Classic trailer scan vs full PDF parser:** `pdf.blood` reads the file into memory and locates the last classic `trailer << ... >>` dictionary, keeping the parser self-contained with zero dependencies at the cost of not supporting PDF 1.5+ cross-reference streams.
- **Explicit revision and key-length validation:** `parse_encryption_dict` rejects revisions other than `2` and `3` and invalid `/Length` values up front rather than exhausting the search space with guaranteed false negatives.
- **Overflow-guarded integer parsing:** `parse_int` checks `i64` bounds before multiplying by 10 to prevent panics or wraparound on malformed PDFs.
- **Sequential checkpoint mode:** When `--checkpoint PATH` is provided, `search` routes to `search_with_checkpoints` instead of parallel slicing so a saved `next_index` always represents a contiguous verified prefix and never skips unchecked candidates.
- **Slice-per-worker progress:** In parallel mode without checkpoints, each worker owns one contiguous slice and updates a dedicated `T{id}` row under `TOTAL` (capped at 8 rows when color mode is enabled). Rendering is throttled to ~60 Hz (`16_666_667` ns).
- **`--dramatic` removed:** An earlier unused `--dramatic` flag was removed rather than silently accepted as a no-op.

## Trust Boundaries and Failure Paths

- Input PDFs are treated as untrusted bytes and opened read-only; no embedded scripts, streams, or external commands are executed.
- All user-facing errors return exit code `1` with contextual messages on `stderr` and empty `stdout`.
- Checkpoint files store only `{"next_index": <u64>}`; passwords are never written to checkpoint files.
- Recovered passwords are written to `stdout` (and echoed to `stderr` summary). Callers running in shared logs should redirect `stdout`/`stderr` appropriately.
