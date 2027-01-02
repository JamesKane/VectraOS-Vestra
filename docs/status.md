# Status of this tree, and how it keeps step with the C tree

VectraOS is written twice, in parallel: in C23 (`../VectraOS`) and here in Vestra
(decision V1). Both follow the same design. This page is the only place that says what
**this** tree has done. "Results in the C tree" in the milestone pages are not about it.

## Where each tree is

2027-01-01, the C tree at `ebb5e01`:

| M | C tree | Here |
|---|---|---|
| 0 Toolchain | done | done, but for the shared library ([M00](milestones/M00-toolchain.md#result)) |
| 1 Boot and kernel core | done, and mended since | done as of C's `d455063` ([retrospective](RETROSPECTIVE.md)); the catch-up below is open |
| 2 Kernel IPC and objects | done | not started |
| 3 System layer | done | not started; waits for [shared libraries](compiler/libraries.md) in the compiler, and VQ4 |
| 4 Drivers and isolation | done | not started |
| 5 Remote loop | done | not started |
| 6 Board session | under way | not started |
| 7 to 13 | not started | not started |

## Catch-up on M1

What changed in C's M1 after `d455063`, found in its log. "Open" was seen in the code here; "check" means
nobody has compared yet.

| C commit | What | Here |
|---|---|---|
| `2dcdc6a`, `4845ccd` | the SBSA watchdog is armed: its control register was never written. An unconfirmed boot is refreshed for 21 s | **open**: only the offset is written, so the watchdog never runs |
| `121e0a5` | the mapping tree's split and join recursed to a depth a program can choose | **open**: `split` and `join` in `kernel/space.vst` recurse |
| `121e0a5`, `d4c0040` | a shrink's walk carried its place over to the next mapping and left pages mapped | check |
| `7019e3c`, `d4c0040` | a context made unlimited, or a thread bound elsewhere, between charge and throttling waits for a refill that no longer applies; two changes of priority can store the older last; a waker must acquire what the core wrote | check |
| `7e5dc51` | a bind can fall after the thread's detach, or two binds cross | check |
| `e93aefb` | a dead domain that is still held can be charged | check |
| `e93aefb` | amd64 with an image above 4 GiB, or with 6 GiB of memory and more | check; `vx` boots with 512 MiB only |
| `e93aefb` | the boot stage invalidates the instruction cache over the kernel it copied | check |
| `9ce8b53`, `04668e2` | a manifest may be shorter than its file; files of fixed size | **open** |
| `f2d378b` | the slot record has a raw partition of its own (decision 56) | **open**: two files on the ESP, as in `d455063` |
| `f2d378b` | a panic in the boot stage returns to the loader | check |
| M3, M4 | operations and limits added to [M01-1](milestones/lld/M01-1-kernel-abi.md) since: `heartbeat`, streams, leases | with their milestones |

Fixed in both already: the other bugs in the [retrospective](RETROSPECTIVE.md#bugs-found-in-the-c-code).

## Order of work

1. The catch-up above, as M2 builds on the scheduler, the spaces and the objects.
2. M2, in the order of [its page](milestones/M02-ipc-objects.md), from [M02-1](milestones/lld/M02-1-ipc-waiting.md).
3. M3, once the compiler builds [shared libraries](compiler/libraries.md) and VQ4 is settled. Its interfaces
   are tried with `comptime` first (V6), which needs no libraries and can start before.

**What can go on beside that.** Libraries without I/O depend only on `base` and are tested on the host, so they
need no kernel work: in C these are `lib/crypto`, `noise`, `wire`, `manifest`, `fat32`, `inet`, `ninep`, `pci`,
`aml`. Kernel work does not split well: one at a time in `kernel/`.

## Keeping step

The pages in `architecture/`, `design/`, `milestones/` and `extraction/` came from the C tree at **`ebb5e01`** and are
this tree's own from then on. `extraction/` is unchanged. To take over what has changed since:

    git -C ../VectraOS diff ebb5e01..HEAD -- docs

Carry over what binds both trees, leave what is about C, and put the new commit in this section and in the
table above. Do the same for code with `git -C ../VectraOS log ebb5e01..HEAD -- kernel boot lib`: a bug fixed there
may be here too. A bug or a gap in the design found here goes back: say so to the owner, as the C tree is
not changed from here.

**What must be equal** in both: operation numbers and statuses, records and byte layouts, the disk layout, the
boot protocol, limits, and the names of checks and benchmarks. So each tree's results can be compared, and
one tree's programs could run on the other's kernel.

**What should not be equal:** the code. The design is carried over, not the C.
