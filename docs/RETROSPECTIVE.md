# Retrospective: M0 and M1 in Vestra

What was done: the toolchain, build tool, libraries, boot chain and kernel core of VectraOS at the
end of M1 (C23, commit `d455063`), designed again in Vestra (`vestrac` 0.5.0-phase5, Vestra2 commit
`1eddb165`), with its standard library and nothing else. System calls, disk layout, boot protocol
and checks are the same. The C tree was not changed.

Debug and release both boot in QEMU on arm64 and amd64, and pass all of C's `userboot` checks and
three more: 3000 throttled threads, the node files, and I/O ports on amd64. All 24 scenarios (12
for each arch) pass in release. In debug they pass too, but without the limit on masked time,
which unoptimized code exceeds (see "Friction points"). The control run fails as it must, and builds
in two different folders are identical. One part of M0 is missing: the dynamic `hello` and its
shared library.

**In short:** Vestra can carry this kernel, and its type system did more here than I expected of a
language this young: lock order, ownership and the reach of unsafe code are checked when compiling.
What holds it back is the compiler, not the design: a few bugs, a tool that left out half of its
answer in silence, no incremental builds, and large code. I would carry on with the pilot, and fix
the first four items under "For the next milestones" before M2.

## Figures

One Mac, single runs, with other work going on at times. The C23, C++ and Rust columns are from
the ports' own retrospectives, taken on other days, so treat small differences in times as noise.

| | C23 | C++26 | Rust | Vestra | Blood |
|---|---|---|---|---|---|
| Clean `vx build`, the tool included | 2.0 s | 9.4 s | 5.1 s | 4.7 s | 13 s, with an empty cache |
| Nothing to do | 0.1 s | 0.2 s | 0.2 s | 0.03 s | 2.1 s |
| After a change to the scheduler | 0.25 s | 1.3 s | 0.65 s, release 3.5 s | 2.9 s, release 3.7 s | 2.4–4.0 s, release only |
| Build output after that build | 8 MB | 325 MB | 141 MB | 3 MB | 7 MB, and a cache of 225 MB |
| `vx test`, building included | 7 min 50 s | 8 s | 5.3 s | 24 s | 10.6 s |
| `size.kernel` arm64 / amd64 | 91 / 95 KB | 117 / 125 KB | 158 / 167 KB | 201 / 238 KB | 91 / 94 KB |
| Null call, instructions counted | 1025 / 1090 ns | 1024 / 1088 ns | 855 / 814 ns | 1186 / 1181 ns | 564 / 683 ns |
| Entry to `userboot`, instructions counted | 13.4 / 108.7 ms | 10.4 / 72.5 ms | 2.3 / 49.7 ms | 4.6 / 73.6 ms | 5.9 / 81.2 ms |
| Longest masked, instructions counted | 1.66 / 1.11 ms | 2.41 / 1.87 ms | 2.0–2.2 / 1.5–1.9 ms | 1.5–1.6 / 1.5 ms | not measured |
| Lines without comments and blanks, no tests | 13 400 | 16 000 | 11 500 | 11 300 | 7 000, of them 2 100 assembly |
| Lines of tests | 4 100 | 5 400 | 4 300 | 3 700 | 1 100 |

- Size and counted figures for Vestra are release builds. "Instructions counted" is QEMU with
  `-icount shift=0`, one nanosecond an instruction. It says nothing of caches or real hardware.
- **Not a blind test.** I had read the C++ and Rust retrospectives, though not their code. Some traps
  and C bugs were known to me beforehand, which helps this port in the comparison.
- **Blood did less, so its column is not like for like.** I measured it in a copy of `VectraOS-Blood`.
  Its first program makes 11 checks. By its own exit report, 44 of the 74 declared operations are
  refused, and the hardware watchdog and heartbeat are missing. That makes it smaller, and may make
  its null call shorter. Its `size.kernel` is given here as the others are, as what is loaded; its own
  report says 112 KB, for the whole file. It does not report masked time.
- The tests themselves run in 1 s. The other 23 s are compiler runs, one after the other: the
  tests, four programs that must be refused, and both kernels again for their stack frames.
- The null call and the masked time were 3060 ns and 16–22 ms at first. Both were faults of my
  design, not of the language: a search through the list of memory at every object lookup, and steps
  of 64 threads where 16 are right.
- Inlining the object lookup makes the null call 15 % shorter and the kernel 41 to 53 KB larger.
  I chose speed, as the budget for size is 800 KB and the one for the call is 100 ns.

## What works well

**Lock order is a compile error.** A lock's rank is part of its type, and a function that locks takes
a token saying what is held. A wrong order, the same lock twice, and the use of an outer token
under a lock each fail to compile. C and Rust find the order only when running. `vx test` compiles
four broken programs, which must be refused: a wrong order, a lock taken twice, a value given up
twice, and a view that outlives its array.

**Unsafe code has a fence around it.** `forbid RawMemory, Mmio, Asm, Extern` at the top of a module
settles for the reader what cannot be in it. 37 of the 59 modules outside the tests forbid raw
memory. The kernel has 95 unsafe blocks (the Rust port counted about 200), over half of them in the
two machine modules. The compiler asks for a `// Safety:` comment on each.

**Values give themselves back.** Pins, references, charges, firmware pages and, in `userboot`, handles
and mappings are `unique` types with a `deinit`. With `throws`, a system call reads as its
successful path. Unlike in Rust, an array of such values can be built from a constant.

**`@nopanic` is a promise that is kept.** In such a function, a conversion that may trap or an index
that is not known is refused. About a quarter of the functions in the machine modules are written this way.

**The same protocol code runs and is model-checked.** Lifetimes, domain ends, waiting and killing are
generic over their atomics. Models also run with a step broken on purpose, which the checker must
catch.

**One `check` covers every configuration.** All targets and features that the code mentions are
checked in one run. Code for amd64 did not rot while I worked on arm64.

**One language from firmware to host tool.** The loader, kernel, first program, tests and `vx` share
packages, for five targets, with no second build system. Assembly takes constants and symbols as
operands, so there are no hand-kept headers of structure offsets.

**It booted early.** arm64 got to the end of `userboot` after one fix, and amd64 after one. The
first was the inference trap below, the second a stack pointer that I had forgotten to set.

## Friction points

**Compiler bugs**, each with a way round:
- A package that is checked before one it depends on gets wrong errors. Packages seem to go by name, not
  by dependency. Our shared package is called `base` because `lib` sorts after `kernel`.
- `addr(TABLE[0])` in a `@nopanic` function passes `check`, and then `build` stops with an internal
  error.
- No table of functions in static data: refused in one form, and in another accepted by `check` and
  refused by `build`. The tests are therefore called one by one.

**`audit --stack` leaves functions out and does not say so.** It listed 89 of the 172 Vestra functions in
the arm64 kernel. My stack limit passed on that list until the count looked low. `vx` now reads the
frames from the generated assembly. An audit that is incomplete must say so.

**An inference trap that reads the wrong memory.** In a function that returns `T?`, a generic
`load(...)` in tail position is taken as `load[T?]`, and reads an optional from raw memory. It
compiles, and the only symptom was a boot stage that refused a good handover. It deserves at least a
warning.

**No incremental build.** The compiler keeps nothing between runs. After a change to the
scheduler, C builds in 0.25 s and Vestra in 2.9 s, and this grows with the kernel.

**Large code.** 201 KB against 91 KB in C, and the largest of the five. Inlining of my own choosing
is a fifth of it. I have not measured the rest; checks that stay on in release are a likely part.

**Nothing between debug and release.** The longest masked stretch is 19 to 21 ms in debug, 13
times that of release, against a limit of 5 ms. So `vx` applies the limit to release only, and says
so.

**Small things that come up daily:**
- No block for a scope alone. `{ }` is a closure and `do { }` needs a `catch`, which leaves
  `if true { }`.
- A line that starts with `.case` continues the line above. The message is good, but I needed it
  seven times in one evening.
- `try f(x)[0]` needs parentheses, and `[11]UInt8?` is an array of optionals.
- Errors about views say "a temporary is gone", but not which one, nor that `@bounded(by:)` is the
  answer.
- `hold` exists twice, as the error type of a closure is not inferred.
- `build` writes into the current directory unless told otherwise.

**Panics.** The handler must be `@nopanic`, so it cannot call the code that writes the panic record. It
gets there by a jump in assembly, which the compiler cannot check. It is given a file and a line but
not the text. There are no frame pointers or unwind tables, so a backtrace is guessed from what
is on the stack.

**This work**
- It has only run on macOS and in QEMU, never on hardware.
- The model checker orders memory as if sequentially consistent, with optional store buffers. It does
  not find a wrong acquire or release. The same holds for the other ports.
- At the end of M1 the arm64 hardware watchdog did not work. The kernel wrote its offset but never its
  control register, so it never ran. I first wrote that it was armed; C had the same bug and found it by
  reading. No machine in QEMU has one, so no run could show it. It is armed now, but has not run on
  hardware ([status](status.md)).
- C's fixes after M1 showed more that was wrong here too: two scheduling races, a missing acquire, a
  recursion that a program could deepen, and a freed account that could still be charged. Neither the
  language nor the tests had shown any of them. All are fixed ([status](status.md)).
- `vx boot` reports the size of the kernel but sets no limit on it.

More detail, and the smaller notes: [findings.md](findings.md).

## Bugs found in the C code

All are in the C tree at `d455063`, found by reading it for this port. Those marked * were already in
the C++ or Rust retrospective. "Now" is its `main` at `9b46d5d`. I read but did not test it; for
the rows marked † I rely on the Rust retrospective.

| Bug at the end of M1 | In Vestra | Now |
|---|---|---|
| The pool's count of frames is read without the lock, as a plain integer, while another core may raise it, and it is raised before the new slots are set up (`object_pin`, `grow`). I see no way for a program to reach this, as names come only from finished objects | atomic, raised last | fixed since, in `9d3644f` |
| All arm64 cores share one panic stack, so two that fail together overwrite each other | one for each core | fixed: the first core owns it |
| * Removing from the deadline heap recurses once per throttled thread, and 3000 overflow the kernel stack | a loop; checked with 3000 | fixed |
| * `log_tail` writes 8 bytes past a record on the stack, in the panic path | the record is the whole slot | fixed |
| * Finishing an abandoned resize takes two critical sections, and can wipe the record of a resize started in between | one critical section | fixed |
| * The loader replaces a node file's size with the bytes read, then frees by it | pages are freed by their own allocation | fixed |
| * `ring_stream_read` goes on for as long as a hostile producer sends empty slots | at most one ring's worth a call | fixed |
| * A domain's cause of death is written before it is known who ended it | written by the winner | fixed |
| * The FAT image can hold one short name twice; a manifest, two names equal up to a NUL; ACPI misses `_S5_` at the very end of a table | fixed, with host tests for the image | fixed, all three |
| * On arm64, unmapping skips the TLB flush if the space's id is of an old generation | such a space is flushed on every id | fixed † |
| * `map` in `kmap.c` links a new table without a barrier after zeroing it | barrier added | fixed † |
| * On amd64, all cores share one stack for NMI, machine check and double fault | one for each core | fixed † |
| * The stage passes on the hardware watchdog's addresses, but the kernel never uses them | refreshed but never armed at the end of M1; fixed since | fixed: armed since `2dcdc6a` |

## For the next milestones

For Vestra:
1. Fix the order in which packages are checked, and the two cases where `check` passes and `build`
   does not.
2. Make `audit --stack` list every function, or say what it left out.
3. Warn when a generic argument is inferred as an optional only from the place of a result.
4. Keep the results for unchanged packages between runs.
5. Add a block for scopes, and name the temporary in errors about views.

For this kernel:
1. Keep the shape: typed lock ranks, `forbid` at the top of each module, a host model of the
   machine, and protocols generic over their atomics.
2. Measure what the 201 KB consist of, then set a limit in `vx boot`.
3. Settle shared libraries before M3.
4. Keep the compiler pinned. Run `vx test`, `vx boot --slots --release` and `vx repro` on each update.
5. Run it on a real arm64 board early: barriers and cache maintenance are what QEMU cannot test.
