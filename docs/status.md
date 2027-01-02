# Status of this tree, and how it keeps step with the C tree

VectraOS is written twice, in parallel: in C23 (`../VectraOS`) and here in Vestra
(decision V1). Both follow the same design. This page is the only place that says what
**this** tree has done. "Results in the C tree" in the milestone pages are not about it.

## Where each tree is

2027-01-01, the C tree at `9d3644f`:

| M | C tree | Here |
|---|---|---|
| 0 Toolchain | done | done, but for the shared library ([M00](milestones/M00-toolchain.md#result)) |
| 1 Boot and kernel core | done, and mended since | done as of C's `d455063` ([retrospective](RETROSPECTIVE.md)); caught up with `9d3644f`, see below |
| 2 Kernel IPC and objects | done | not started |
| 3 System layer | done | not started; waits for [shared libraries](compiler/libraries.md) in the compiler, and VQ4 |
| 4 Drivers and isolation | done | not started |
| 5 Remote loop | done | not started |
| 6 Board session | under way | not started |
| 7 to 13 | not started | not started |

## Catch-up on M1

What changed in C's M1 after `d455063`, found in its log, and what came of it here. All of it is dealt with but for
what is under M3 and M4.

| C commit | What | Here |
|---|---|---|
| `2dcdc6a`, `4845ccd` | the SBSA watchdog is armed: its control register was never written | fixed: the boot stage arms it in its jump, and the kernel restarts it at points of its start. **Not run on hardware**, see below |
| `121e0a5` | the mapping tree's split and join recursed to a depth a program can choose | fixed: loops; checked with 8000 mappings placed so that the tree is a list |
| `121e0a5`, `d4c0040` | a shrink's walk carried its place over to the next mapping and left pages mapped | was never here: each mapping keeps its own place |
| `121e0a5` | a TLB flush skipped for an id that ran out; a kernel table linked before its zeroes | were never here |
| `7019e3c`, `d4c0040` | a context made unlimited, or a thread bound elsewhere, between charge and throttling waits for a refill that no longer applies | was here, fixed: the thread is looked at again and put into the heap under its context's lock |
| `7019e3c` | two changes of priority can store the older last | was here, fixed: stored under the context's lock |
| `7019e3c` | a waker must acquire what the core wrote | was here, fixed. The model checker cannot show it |
| `7e5dc51` | a bind can fall after the thread's detach, or two binds cross | was never here: only whoever marked a context moves the thread to it, and a bind that finds the thread ended takes the mark back |
| `e93aefb` | a dead domain that is still held can be charged | was here, fixed: the account's record stays until the domain's goes |
| `e93aefb`, `d4c0040` | one fault or panic stack for several cores | was never here |
| `e93aefb`, `d4c0040` | amd64 with an image above 4 GiB, or with much memory | was here, fixed; a scenario boots both arches with 6 GiB. More than 124 GiB without 1 GiB pages resets, which has not been tried |
| `e93aefb` | the boot stage invalidates the instruction cache over the kernel it copied, and cleans the code it runs with the caches off | was missing, added |
| `9ce8b53`, `04668e2` | a manifest may be shorter than its file; files of fixed size | done, with a scenario. The `VXNF` envelope comes with M5 |
| `f2d378b` | the slot record has a raw partition of its own (decision 56) | done; a scenario checks that counting a try writes one sector |
| `f2d378b` | a panic in the boot stage returns to the loader | was missing, added, with a scenario |
| `9d3644f` | the object pool's count of frames | was never here; the [retrospective](RETROSPECTIVE.md#bugs-found-in-the-c-code) lists it |
| M3, M4 | operations and limits added to [M01-1](milestones/lld/M01-1-kernel-abi.md) since: `heartbeat`, streams, leases | with their milestones |

**The watchdog.** No machine that `vx` boots has one. The arming code was run once with a page of memory in the place of
its frame, and the kernel found the right offset and the enable bit there; that a real one then resets the machine is
for a board session. Until M3 brings `heartbeat`, the kernel refreshes an unconfirmed boot as it does a confirmed
one: the 21 s of platform §4.5 come with that operation.

Fixed in both already: the other bugs in the [retrospective](RETROSPECTIVE.md#bugs-found-in-the-c-code).

## Order of work

1. M2, in the order of [its page](milestones/M02-ipc-objects.md), from [M02-1](milestones/lld/M02-1-ipc-waiting.md).
2. M3, once the compiler builds [shared libraries](compiler/libraries.md) and VQ4 is settled. Its interfaces
   are tried with `comptime` first (V6), which needs no libraries and can start before.

**What can go on beside that.** Libraries without I/O depend only on `base` and are tested on the host, so they
need no kernel work: in C these are `lib/crypto`, `noise`, `wire`, `manifest`, `fat32`, `inet`, `ninep`, `pci`,
`aml`. Kernel work does not split well: one at a time in `kernel/`.

## Keeping step

The pages in `architecture/`, `design/`, `milestones/` and `extraction/` came from the C tree at **`ebb5e01`** and are
this tree's own from then on. `extraction/` is unchanged. To take over what has changed since:

    git -C ../VectraOS diff ebb5e01..HEAD -- docs

Carry over what binds both trees, leave what is about C, and put the new commit in this section and in the
table above. Do the same for code with `git -C ../VectraOS log 9d3644f..HEAD -- kernel boot lib`: a bug fixed there
may be here too. A bug or a gap in the design found here goes back: say so to the owner, as the C tree is
not changed from here.

**What must be equal** in both: operation numbers and statuses, records and byte layouts, the disk layout, the
boot protocol, limits, and the names of checks and benchmarks. So each tree's results can be compared, and
one tree's programs could run on the other's kernel.

**What should not be equal:** the code. The design is carried over, not the C.
