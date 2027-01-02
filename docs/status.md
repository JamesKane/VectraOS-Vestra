# Status of this tree, and how it keeps step with the C tree

VectraOS is written twice, in parallel: in C23 (`../VectraOS`) and here in Vestra
(decision V1). Both follow the same design. This page is the only place that says what
**this** tree has done. "Results in the C tree" in the milestone pages are not about it.

## Where each tree is

2027-01-01, the C tree at `9d3644f`:

| M | C tree | Here |
|---|---|---|
| 0 Toolchain | done | done, but for the shared library ([M00](milestones/M00-toolchain.md#result)) |
| 1 Boot and kernel core | done, and mended since | done as of C's `d455063` ([retrospective](RETROSPECTIVE.md)); caught up with `9d3644f` but for three board fixes, see below |
| 2 Kernel IPC and objects | done | under way: steps 1 and 2 of [its order](milestones/M02-ipc-objects.md#order), see below |
| 3 System layer | done | not started; waits for [shared libraries](compiler/libraries.md) in the compiler, and VQ4 |
| 4 Drivers and isolation | done | not started |
| 5 Remote loop | done | not started |
| 6 Board session | under way | not started |
| 7 to 13 | not started | not started |

## Catch-up on M1

What changed in C's M1 after `d455063`, found in its log, and what came of it here. The rows marked **open**
are for a board, and owed before the first session on one.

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
| `a160d26` | a frame buffer that lies in RAM was handed to the kernel as free | **open** |
| `9b47286` | what the Sky1's firmware leaves: state of EL2 that can trap EL1, GICv4's wider redistributors, a GIC-700 erratum, the PMU; a scenario with firmware at EL2 | **open** |
| `e0efcfe` | the other cores are turned off before a reset or a power off | **open** |
| `685f338` | seven bugs reported by the C++ port | were never here, or fixed in M1: see the [retrospective](RETROSPECTIVE.md#bugs-found-in-the-c-code) |
| `9d3644f` | the object pool's count of frames | was never here; the [retrospective](RETROSPECTIVE.md#bugs-found-in-the-c-code) lists it |
| M3, M4 | operations and limits added to [M01-1](milestones/lld/M01-1-kernel-abi.md) since: `heartbeat`, streams, leases | with their milestones |

**The watchdog.** No machine that `vx` boots has one. The arming code was run once with a page of memory in the place of
its frame, and the kernel found the right offset and the enable bit there; that a real one then resets the machine is
for a board session. Until M3 brings `heartbeat`, the kernel refreshes an unconfirmed boot as it does a confirmed
one: the 21 s of platform §4.5 come with that operation.

Fixed in both already: the other bugs in the [retrospective](RETROSPECTIVE.md#bugs-found-in-the-c-code).

## M2 so far

| Step | Here |
|---|---|
| 1 `Sys` and the test list | the operations of step 2 in `base/sys.vst`; the test list is the one program `userboot`. Test programs of their own come with the steps that need them |
| 2 Signal, Doorbell, address wait, Wait_Set | done, with `thread_cancel`, deadlines with leeway, `random_read` before the seed, and the wake at a thread's exit |
| 3 Endpoints and calls | in part: `endpoint_create`, `call`, `recv`, `reply` and `reply_recv`, with handles, in `kernel/ipc.vst`, after the model in `tests/callmodel.vst`. Missing: pending calls, badges, notices, then donation and handover |
| 4 to 7 | not started |

What step 2 rests on, in QEMU on both arches, debug and release:

- Host: 13 tests through the system calls, among them random events on three cores that must leave no thread, deadline
  or byte behind; 4 models with 7 mutations (raise, address wait, cancel, registration).
- **Broken on purpose**: 16 changes to the kernel's code in a copy. The first tests missed 6 of them. Two of those need a
  race that one host thread cannot make, and are mutations of the models instead; for the other four the tests were sharpened.
- `userboot`: `wait.signal`, `wait.address`, `wait.set`, `wait.ends`, `wait.ping-pong`, and `kernel.many-waiters`
  with 10,000 threads asleep on one word, on one signal, and in a domain that is killed. C has the last name; the
  `wait.*` lines are this tree's until it has C's program `tests/m2/wait`.
- Counted masked time with all that: 2.9 ms on arm64, 2.2 ms on amd64. All 32 scenarios pass in release.

What the first part of step 3 rests on:

- Model: reply, closed or kept token, deadline and endpoint's end against each other, with 5 mutations.
- Host: 13 tests (`tests/ipc.vst`). The last has 12 threads on three cores call, answer, send endpoints to each other,
  cancel and kill at random, and every byte must come back.
- **Broken on purpose**: 20 changes to the kernel in a copy. One was missed at first, slots that were set aside and not
  given back, and has a test now.
- `userboot`: `ipc.calls`, `ipc.races` and `ipc.kills`. `ipc.races` ran 280 times more, 200 of them
  on an overloaded host. They are this tree's names until it has C's program `tests/m2/ipc`.
- Counted masked time with that: 2.4 ms on arm64, 2.5 ms on amd64. All 32 scenarios pass in release.

Found on the way, and fixed: ended threads and contexts were on the slow reclaim queue (M01-2 §4.3), and a thread
whose fault ended its domain faulted again until the domain's walk came to it.

**A lost wakeup, found by one boot of many** (arm64, in `wait.set`; the run of all scenarios hung there for 180 s). A core
ran queued work once more after it had picked its next thread, or none. Since M2 that work wakes threads, and one that
was put on this same core was kicked by nobody: the core slept with a ready thread on its list. The work now comes
before the pick (M01-4 §4.3), and `waits.woken-as-it-idles` fails without that. 30 arm64 boots in a row passed since;
that this was the hang seen is inferred, as it was never caught in the act. **For the C tree**: `sched_next` has the
same order, and `enqueue` does not kick its own core either. Read there, not reproduced.

Not there yet: `addr_wait` takes an `owner` and lends it nothing, as donation comes with calls; a wait set takes
signals, threads and domains only.

## Order of work

1. The rest of M2, in the order of [its page](milestones/M02-ipc-objects.md), from [M02-1](milestones/lld/M02-1-ipc-waiting.md).
2. M3, once the compiler builds [shared libraries](compiler/libraries.md) and VQ4 is settled. Its interfaces
   are tried with `comptime` first (V6), which needs no libraries and can start before.

**What can go on beside that.** Libraries without I/O depend only on `base` and are tested on the host, so they
need no kernel work: in C these are `lib/crypto`, `noise`, `wire`, `manifest`, `fat32`, `inet`, `ninep`, `pci`,
`aml`. Kernel work does not split well: one at a time in `kernel/`.

## Queued for the C tree

Found here, for its owner when the board session leaves time (owner, 2027-01-01). Nothing has been sent.

| Where | What | How sure |
|---|---|---|
| `kernel/base/sched.c`, `sched_next` and `enqueue_spread` | queued work runs after the next thread is picked. If it wakes a thread onto the same core, nobody kicks that: the core idles with a ready thread on its list. Here the work was moved before the pick | read, not reproduced there; here it failed a host test, and fits a hang of one arm64 boot |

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
