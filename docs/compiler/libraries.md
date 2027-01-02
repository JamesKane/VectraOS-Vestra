# For the compiler: shared libraries on a system of our own

**SPEC §13.3 is not built**, and VectraOS needs it for M3: every program but the boot chain and the
first few is dynamic ([system §11](../design/system.md)). `docs/09-backend.md` of Vestra says so itself:
"Dynamic linking (§13.1, §13.3–§13.5) is not started".

Seen with `1eddb165` and with `a18464b`, which this tree pins and was the newest on 2027-01-01.

## Reproduce

[libraries/](libraries/) is the smallest system of §13.3: `platform` defines the targets, `root` is the system's image,
`mathlib` a library, `app` a program with `main` that uses it. The sources pass `check` by themselves.

    VESTRAC=/path/to/vestrac docs/compiler/libraries/run.sh

Expected: an image and two ELF shared objects for each arch. Seen:

| What the spec has | What the compiler says |
|---|---|
| `system` in `[[target]]` (§13.2, §13.3) | unknown key `system` in `[[target]]` |
| `exports` on a `program` that is the system's image (§13.3) | `exports` is for a `library`, not a `program` |

Without a `system`, the kinds `library` and `c-library` are refused for a freestanding target. That is as §13.2 says.

## Where it stops elsewhere

| Image | `aarch64-macos` | `aarch64-linux` |
|---|---|---|
| `c-library` | built | built: a real ELF shared object, bound at load, with `DT_HASH` |
| `library` | `check` passes, `build` refuses | the same |

- So writing a shared object works. What is missing is the Vestra interface (§13.1) and everything a `system` brings.
- `build` says "the package lists no program or `c-library`" for a package that lists a `library`. It should say
  that the kind is not built yet, and `check` should say it too.
- `docs/09-backend.md` also says "`c-library` images are not built", which is out of date.

## What M3 needs, in order

1. `system` in a target, `exports` on its image, and the kind `library`, for both arches: interface files with
   their hash, records, `vestra_start`, and `uses` in a program.
2. Relocations held to what our loader accepts ([system §11.3](../design/system.md)): relative, absolute 64-bit, `GLOB_DAT`,
   `JUMP_SLOT`, thread-pointer offsets and TLS descriptors, all in writable segments, and no segment both
   writable and executable.
3. `vestra build --relocations` for these images, so that `vx` can check them.
4. Later: `loadable` images (§13.4), for plugins. Replaceable libraries (§13.5) are not needed (decision 47).
