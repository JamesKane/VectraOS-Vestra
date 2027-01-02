# M0: Toolchain

Needs: nothing. Host only.

**Done here 2027-01-01**, but for the shared library. See [Result](#result).

## Goal

One build description produces freestanding static arm64 and amd64 programs, a
UEFI application, shared libraries and host test programs from Vestra source.

## Scope

| In | Out |
|---|---|
| `vestrac` and its library pinned by commit; targets and output contract ([M00-1](lld/M00-1-targets-and-output.md)) | C++, rv64 |
| macOS as build host; Linux comes later (V4) | |
| `vx` skeleton in Vestra: build, disk image, FAT, QEMU runner | `vx` session commands (M5) |
| repository layout, module graph, host test harness | |
| the first C runtime pieces: memory and string functions, panic, formatting | heap, threads, collections (M2) |
| interface hash and stamp notes ([system §11.4](../design/system.md)) | the loader (M3) |

## Parts and order

1. Pin the toolchain and write M00-1.
2. Freestanding QEMU arm64 first, amd64 in the same change where code is shared.
3. **Build description and `vx`**: one declaration of modules and their
   dependencies ([platform §7.1](../design/platform.md)), disk image, FAT, QEMU
   runner.
4. **Host tests** with sanitizers; pure modules under `lib/` (slot record, ELF,
   ACPI) can then start under M1's LLDs.

## Interfaces others rely on

- `vx build` for `arm64` and `amd64` freestanding, UEFI and host targets;
  `vx test`; the module description format.
- Output contract: static PIE with relative relocations only for boot and
  stand-alone programs; PE32+ for loader and boot stage; section and entry
  control.
- A compiler identity string usable in the build stamp.
- Repository layout: [M00-1 §3.4](lld/M00-1-targets-and-output.md).

## Findings to close

F-platform-18, -19 (one module graph, no self-calling build), -27 (one tier),
-29 (one set of [names](../architecture/names.md)).

## Low-level designs

| id | Title | Must settle | Reviewer |
|---|---|---|---|
| M00-1 | Targets and output | flags per target, interrupt entry, linker scripts, PE32+, runtime symbols, debug info, how `vx` is first built | Opus: a shared interface |

Notes, no LLD: **M00-3 Packages and build**: [platform §7.1](../design/platform.md)
gives the shape and a wrong description is edited. Watch: module graph,
host/target sharing, the remote set's dependency check (remote-loop R3, R4).

## Hardware sessions

None.

## Exit criteria

- A program boots under edk2 in QEMU arm64 and amd64 (UEFI application, then
  a static PIE it loads), writes to the serial port, takes a timer interrupt and
  panics through its own handler.
- The same pure module runs in a host test and on target.
- The image built twice from a clean tree; differences reported.

## Risks and unknowns

- Shared libraries: the compiler does not build them yet ([report](../compiler/libraries.md)).

## Questions

None open.

## Result

| Exit criterion | Shown |
|---|---|
| a program boots under edk2 on both arches, writes serial, takes a timer interrupt, panics through its own handler | `./vx boot` and `./vx boot --slots`, debug and release, with M1's loader and kernel; there is no boot proof of its own |
| the same pure module runs in a host test and on target | `base/`: host tests, and linked into loader, boot stage and kernel |
| the image built twice; differences reported | `./vx repro`: 12 outputs, none differ; a copy in another folder gave the same bytes |

Run on macOS arm64 only. **Not done:** the dynamic `hello` and its shared
library ([the compiler lacks them](../compiler/libraries.md)), the interface hash and ELF notes, and a
Linux build host (V4).
