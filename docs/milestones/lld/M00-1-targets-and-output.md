# LLD M00-1: Targets and output

Milestone: [M0](../M00-toolchain.md).
Status: written from the code of M0 and M1, 2027-01-01; not reviewed. It replaces
the C tree's M00-1, which describes Clang, lld and the `module` files.

## 1. Scope

How the compiler is found, the targets, the image forms, how `vx` is first built,
packages, commands, the disk image and the QEMU harness.

Not here yet: shared libraries (VQ2 in [open decisions](../../architecture/open-decisions.md)),
ELF notes and the interface hash (§3.5).

## 2. Ownership

| Thing | Owner |
|---|---|
| a package | its `Vestra.toml`, the only declaration of its modules and dependencies |
| `build/` | `vx`; nothing is written outside it, and deleting it is always safe |
| `.toolchain/vestrac`, `.toolchain/std` | `.toolchain/fetch`; not in git |

## 3. Interfaces

### 3.1 Toolchain

`.toolchain/PIN` names a commit of Vestra. `.toolchain/fetch` builds that commit and puts
compiler and library beside it; it needs git, Swift and LLVM 23. `VESTRA_REPO` names another
place to clone from. `.toolchain/v` runs the compiler with its own library. Nothing else may run
`vestrac`. A change of PIN makes every output stale.

`./vx` is a shell script: it fetches the compiler if there is none, builds `tools/vx` into
`build/host/vx` if that is older than its sources, and runs it.

### 3.2 Targets

| Target | For |
|---|---|
| `aarch64-freestanding`, `x86_64-freestanding` | kernel and programs; static PIE |
| `aarch64-uefi`, `x86_64-uefi` | loader and boot stage; PE32+ |
| `aarch64-macos` | `vx`, host tests |

Arch names in `vx` and in paths are `arm64` and `amd64`. The kernel is built with `nofp = true`: no FP
or SIMD register, in its dependencies too. Freestanding amd64 code has no red zone.

Variants are `debug` and `release` (`--release`). Checks of the language stay on in both.

### 3.3 Image forms

A freestanding image is an ELF64 static PIE with relative relocations only, no segment both writable and
executable, and no two segments on one page. `vx` loads each one with `base/elf`, the boot stage's own
parser, and fails on what that refuses. Placement is by `image.ld`, which must lie inside the package;
the copies in `kernel/` and `user/` are the same.

Interrupt and exception entry is `@naked` functions and `asm` blocks in `entry.vst` of each arch.

### 3.4 Packages

| Path | What |
|---|---|
| `base/` | what several programs share; the C tree's `lib/` |
| `boot/loader`, `boot/stage`, `kernel/`, `user/` | one image each |
| `tests/` | host tests, and programs that must fail or must not compile |
| `tools/disk`, `tools/vx` | the disk image, and the build tool |

`services/`, `drivers/` and `apps/` appear with their first package, one package to a program. Every `.vst`
file below a package's root is named in its `[modules]`.

**Names.** Packages are checked in the order of their names (finding 5), so until the compiler is fixed
a package with generic code must sort after the ones it depends on. That is why it is `base`, not `lib`.

### 3.5 Commands

| Command | Does |
|---|---|
| `./vx build` | every image, both arches, in parallel |
| `./vx test` | host tests; code that must be refused; the kernel's stack frames, 2 KB at most |
| `./vx boot` | builds, writes the ESP image, runs QEMU, judges the log. `--control` must fail; `--counted` counts instructions; `--slots` runs the scenarios |
| `./vx check` | `vestrac fmt` and license lines |
| `./vx repro` | builds twice and compares |

Not here yet: ELF notes with the stamp and the interface hash ([system §11.4](../../design/system.md)). They
come with shared libraries, and the hash must be settled then.

### 3.6 Disk image

`tools/disk` writes it: 64 MiB, GPT, one FAT32 EFI System Partition, fixed GUIDs, serial and times, so
equal inputs give equal images. It refuses a file set that does not fit, a name FAT cannot hold,
and a path given twice, before it writes anything. The C tree has moved the slot record to a partition
of its own; this one has not ([status](../../status.md)).

## 4. Behaviour

An output is stale if the SHA-256 over the compiler's PIN, its command and all its inputs differs from the one in
`<output>.made-from`. The compiler keeps no cache, so a stale image is a full build of it.

QEMU runs under TCG: arm64 `virt` with `gic-version=3`, amd64 `q35`, four cores. Only the serial log is judged.

## 5. Tests

| Invariant | Broken on purpose by |
|---|---|
| the verdict | `./vx boot --control` |
| the image writer | host tests with their own reader, and refused file sets |
| lock order, ownership, lifetimes | `tests/refused`, four programs |
| equal inputs, equal images | `./vx repro` |
