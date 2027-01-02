# VectraOS in Vestra

A capability microkernel OS, written in Vestra in parallel with the C23 tree in `../VectraOS`.
Read [docs/status.md](docs/status.md) first: what is done, what is next, how the trees keep step.
The design is in `docs/`; the process for a milestone is in `docs/milestones/README.md`.

## Rules

- `../VectraOS` is the reference and is **read only**. Its design binds; its code is not to be transliterated. Look
  for its bugs while reading, and do not carry them over.
- Do not use `../VectraOSinVectra`, in any way. Do not copy code from the other siblings.
- `../../Vestra2` is the language, read only from here. Its `SPEC.md` decides; `PRIMER.md` is the quick way in.
- Operation numbers, statuses, byte layouts, limits and names of checks are equal to C's.
- A change to the design goes into `docs/` in the same commit. Record what this tree has shown in `docs/status.md`.
- New notes on the language or the compiler go into `docs/findings.md`, numbered on.

## Commands

    ./vx build | test | boot | check | repro        --release, --arch arm64|amd64
    ./vx boot --counted --release                   figures that do not vary; masked time must be under 5 ms
    ./vx boot --slots                               all scenarios, about 8 min
    ./vx telemetry --site                           counts HEAD, and puts the figures into ../vectra-os.org/index.html
    .toolchain/v check --package kernel --all-targets
    .toolchain/v explain <code>

Before a commit: `./vx test`, `./vx check`, `./vx boot`. After a change to boot, panic or scheduling also `--slots`.
Two `vx` runs in one tree disturb each other. Wall-clock figures in QEMU mean nothing; use `--counted`.

## Writing Vestra here

- `forbid RawMemory, Mmio, Asm, Extern` at the top of every module that can do without. Every `with` of one
  needs a `// Safety:` comment that says why it holds.
- Give a value read by a generic function its type first: `let v: T = load(...)`. In the tail of a function that
  returns `T?` it is otherwise read as `T?` (finding 17).
- No block for a scope alone (`if true { }`), no nested functions, no overloading. Write `return .case`, not a line
  that starts with `.case`. `(try f(x))[0]` needs its parentheses.
- Kernel work is done in bounded steps, with no recursion to a depth that a program can choose.
- Statics that are not zero land in the image file.
- Every `.vst` file is named in its package's `Vestra.toml`. No `const` inside a function.
