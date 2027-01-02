# VectraOS in Vestra

VectraOS is a capability microkernel operating system. This is its implementation in Vestra, in
parallel with the one in C23, and after the same design. It runs in QEMU on arm64 and amd64.
Milestones 0 and 1 are done: the toolchain, the boot chain and the kernel core.

- [docs/status.md](docs/status.md): what is done, what is next, how the two trees keep step
- [docs/architecture/overview.md](docs/architecture/overview.md): the design, and where its pages are
- [docs/milestones/](docs/milestones/README.md): the order of work
- [docs/RETROSPECTIVE.md](docs/RETROSPECTIVE.md) and [docs/findings.md](docs/findings.md): what Vestra was like

## Use

Needs macOS on Apple silicon, LLVM and QEMU with its UEFI firmware (Homebrew's `llvm` and
`qemu`), and Swift to build the compiler. `.toolchain/PIN` names the commit of Vestra that is used: the
first `./vx` builds it, which takes some minutes, and so does the first after the pin has moved.
`VESTRA_REPO` names a local checkout to clone from. `vx` builds itself when it is out of date.

    ./vx build              everything, for both arches
    ./vx test               the host tests, the model checker, the code that must be refused, the stack frames
    ./vx boot               boots the system and judges the run
    ./vx boot --control     a run that must be judged a failure
    ./vx boot --counted     a run with instructions counted, for figures that do not vary
    ./vx boot --slots       the boot, panic, protection and latency scenarios
    ./vx check              formatting and license lines
    ./vx repro              builds twice, and compares
    ./vx telemetry          counts the written lines of HEAD; --site puts them into ../vectra-os.org

`--release` and `--arch arm64|amd64` go with any of them that build. Images and logs are in
`build/<variant>/<arch>/`.

## Layout

| | |
|---|---|
| `base/` | What several programs share: `abi`, `handoff`, the wire formats, `ring`, `efi` for UEFI programs, `sys` for the kernel's users |
| `boot/` | The loader, which picks a slot, and the boot stage, which starts the kernel |
| `kernel/` | One package. `arm64/`, `amd64/` and `host/` hold what differs; `host/` is a model of a machine, for the tests |
| `user/` | `userboot`, the first program, which checks the kernel from outside |
| `tests/` | The host tests and the model checker, two boot stages that fail, and `refused`, which must not compile |
| `tools/` | `vx` and the writer of the disk image |

## Not here

M0's `hello`, a dynamic program with the shared library `sample`. C builds and inspects the two
in M0 and first runs them in M3. What else is missing is in [docs/status.md](docs/status.md).
