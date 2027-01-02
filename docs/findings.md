# Findings about Vestra, as they came up

Raw notes for the retrospective. Compiler: see `.toolchain/PIN`.

1. Shift amount starting with a literal: `x << (8 * k)` with `x: UInt64`, `k: Int` is refused
   ("cannot assign Int to UInt64"); `k * 8` is accepted. SPEC §4.1 says the amount may be of any
   integer type. Found in lib/digest.vst.
2. `static T: [1]Case = [Case(run: addr(f))]` with `run: fn() -> Unit`: "cannot be evaluated at
   compile time"; a bare `f` "cannot be resolved in comptime". The closure `{ => f() }` passes
   `check`, then `build` says "code generation does not yet handle a `fn() -> Unit` of this value".
   So no table of functions in static data; tests are called one by one instead.
   SPEC §4.3 allows `addr(decl)` in a static initializer.
3. A function that takes a `Span` and an enum and returns a view: the enum temporary bounds the
   result, so the view dies with the statement. By the rules (§5.4), but surprising for a one-byte
   value; `@bounded(by: data)` fixes it, and the message does not say which temporary it means.
4. `build` writes the image into the current directory under the image's name, not into the package
   or a build folder; the package `tests` with an image `tests` then fails in the linker with "Is a
   directory". `-o` avoids it.
5. Compiler bug: a package that is checked before one it depends on. With `t` depending on `k` and
   `l`, and `k` on `l`, a generic `func g[W: at.Word](_ w: W) using W.Env` in `k` fails with "type
   parameter `W` has no associated type `Env`", though `check --package k` alone passes. Renaming
   `k` to `z` makes it pass, and the order in `[dependencies]` does not matter: packages seem to go
   by name, not by dependency. Cost: our shared package is called `base`, not `lib`, so that it
   sorts before `kernel`. Four-file reproduction was made in the session's scratchpad.
6. One conformance for each type constructor: `Atomic[UInt32]` and `Atomic[UInt64]` cannot both
   conform to a protocol. All protocol words are therefore 64 bits wide.
7. `nofp` refuses lane-wise array arithmetic at check time, in dependencies too (`base.digest`):
   a good catch, as it would have used vector registers in the kernel.
8. A raw view needs a source to be returned; a pool in a `static` that lends with
   `@bounded(by: self)` gives views that last. Good once found; the message ("a temporary is gone")
   does not point there.
9. A new line that starts with `.case` continues the line above, so a block that ends with
   `.done` on its own line after a statement is an error. Clear message with the fix (write
   `return .done`), but it came up seven times in one evening.
10. Lock order is checked by the compiler (`kernel.lock`): a wrong order, the same lock again and the
   use of an outer token under a lock are three different compile errors. The C has a run-time rank
   check and a test that it panics.
11. The error type of a generic `throws(E)` parameter is not inferred from a closure, throwing or not;
   so `hold` exists twice, and the throwing one is fixed to `abi.Status`.

12. **Compiler bug**: `addr(TABLE[0])` in a `@nopanic` function passes `check` and fails
    in `build`: "internal error: MIR rule 8 in _Vkernel.machine.core: a check for bounds".
    The spec says that a constant index is checked at compile time. Round it: `addr(TABLE)`.
13. **Panic handler**: must be `@nopanic`, so nothing useful may be called from it. Jump
    out of it through `asm` with a `sym:` operand. It gets a file and a line, not the text
    given to `panic`.
14. No frame pointers and no unwind tables: a backtrace has to be guessed from the stack.
15. A view made from a raw pointer that is a temporary "views" that temporary. Bind the
    pointer to a `let` first, or lend through a unit struct in a `static`.
16. Each `with` in a `@naked` function wants its own `// Safety:` comment besides the one
    on the function.
17. **Inference trap, the worst of the session**: in a function that returns `T?`, a generic
    `load(...)` in tail position is inferred as `load[T?]`, and reads an *optional* out of raw
    memory. It compiles, and the boot stage refused a good handover. Give the value a type first:
    `let value: T = load(...)`.
18. `audit --stack` leaves out functions and does not say so: 89 of the 172 Vestra functions in the
    arm64 release image, 93 of 182 on amd64. `vx test` passed a stack limit on that list until the
    count looked low. It now reads the frames from `--emit-asm`.
19. `--emit-asm -o X` writes the linked image to `X` and the assembly to `X.s`. Without `-o` it puts
    `<image>.s` into the current directory.
20. There is no block for a scope alone: `{ … }` is a closure and `do { … }` needs a `catch`. The
    message points past the block. What is left is `if true { … }`.
21. No nested functions, no overloading, and keywords that one wants as names (`copy`, `some`, `in`).
22. `[11]UInt8?` is an array of optionals. An optional array needs a `typealias`.
23. `try f(x)[0]` does not parse as `(try f(x))[0]`, nor does `.member` after such a `try`.
24. A linker script must be inside its package, so `kernel/image.ld` and `user/image.ld` are copies.
25. The compiler keeps no cache and builds one package a run. Every build is a full one: a change to
    the scheduler costs as much as building the whole kernel.
26. Good: `check` covers every combination of target and feature that guards mention, in one run.
    Code for the other arch does not rot unnoticed. But a type error hides the flow errors after it.
27. Good: arrays of values that cannot be copied (`[X.NONE; N]`) work with a `const`.
28. **Shared libraries are not built** for a system of one's own (SPEC §13.3): [report](compiler/libraries.md).
29. Vestra `a18464b`, which this tree pins since 2027-01-01, says it fixes 1, 5, 12 and 18. Tried here: 5, with a
    generic package that sorts before the one it depends on. The images it makes are as large as before.
30. No `const` inside a function: "expected newline or ';'". Nothing says that a `const` belongs to a module.
31. `addr(x)` of a local is refused with "cannot find `static` declaration `x`". Clear once known: an address for
    `asm` has to come from a static, or be made in the assembly.
32. Two import forms that one tries are refused: `import a.b.{c}` and `import a.b as c`, both with "expected newline
    or ';'". What several modules share needs a module of its own.
33. `with` cannot name a parameter, as it opens a capability block. Six messages for one such line, and the third
    is the one that says why.
34. An unoptimized `match` over many cases keeps every case's values in one frame: `run` in `user/userboot.vst` has
    1.1 KiB, and overflowed stacks of 1 KiB without a word. The release build fits.
35. Good: linear types carried the waits. A wait that was won and not yet finished is a value (`wait.Armed`,
    `wait.Woken`) that every path must use up, or it does not compile.
36. `a + b >> 20` is `(a + b) >> 20`, as in C, but no warning says so, where C compilers have one. In `ipc.races` it made
    deadlines of a few microseconds into small numbers, and now and then into 1, which is a poll.
