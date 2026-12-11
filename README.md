# PODEM

PODEM (Path-Oriented Decision Making) is an automatic test-pattern generation algorithm for single stuck-at faults in combinational circuits. Prabhakar Goel published it in 1981 ("An Implicit Enumeration Algorithm to Generate Tests for Combinational Logic Circuits," *IEEE Transactions on Computers*). The search chooses an objective (a line and a logic value that would excite the fault or help the fault effect reach an output), backtraces that objective to a primary input, and implies the assignment. If that choice fails, it tries the opposite value.

This repository is a C implementation of that search for ISCAS `.isc` netlists. Every source file under `src/` is C.

## What a run does

`./project` reads one netlist and writes one report.

1. The parser in `src/input.c` loads the `.isc` file into a gate table. It accepts `inpt`, `from`, `buff`, `not`, `and`, `nand`, `or`, `nor`, `xor`, and `xnor`. Lines that start with `*` are comments. The `>sa0` and `>sa1` markers in the netlist are skipped; they do not choose which faults are targeted.
2. The program counts nodes with no fanin and nodes with no fanout, and prints those counts as `Npi` and `Npo`. It prints the highest node id twice: once as `Total:` from `ReadIsc`, and once as `Total no of gates:`.
3. For every node whose type is non-zero, `src/main.c` calls `podem` twice. The internal value `D` is written as stuck-at 0 (`g<id>/0`). The internal value `DB` is written as stuck-at 1 (`g<id>/1`). Node ids are the numbers from the netlist, and the loop runs from 0 through the highest id. A type of 0 means the slot was never filled in, and that id is skipped.
4. Each attempt sets every gate to `X` (`XD` in `src/input.h`). `podem_recursion` in `src/user.c` asks `getObjective` for a line to justify and `backtrace` walks that line to a primary input, counting `NOT`, `NAND`, and `NOR` as inversions. `LogicSimAndImpl` assigns the chosen input and evaluates gates in index order. At the fault site it injects `D` or `DB` when the good value is the opposite of the stuck value. A gate still at `X` with `D` or `DB` on a fanin is placed on the D-frontier.
5. The attempt returns `SUCCESS` when `D` or `DB` is on a node with no fanout. It returns `FAILURE` when the objective or the backtrace has gate id `-1`, and the report prints that as `UNTESTABLE`. It returns `TIMEOUT` when `clock()/CLOCKS_PER_SEC - start_time > MAX_T` with `MAX_T` equal to `0.2`. `clock_t` and `CLOCKS_PER_SEC` are integers on glibc, so the division truncates to whole seconds. A timed-out attempt ends when process CPU time crosses a one-second boundary.
6. After the last fault, the program prints three shares of the faults this run attempted: `SUCCESS` as `Fault Coverage`, `FAILURE` as `Untestable`, and `TIMEOUT` as `Timeout`. The same three lines are appended to the report.

`is_podem_fail` runs on every recursive step. Its result is stored in a local that nothing reads, so that check does not end the search.

`print_pattern` writes the fault id, the stuck-at value, and the status. `printPI` formats the primary-input assignment and is never called, so the report has no test vector.

`ReadPattern` and `LogicSim` are compiled into the binary. `main` does not call them. Implication uses five-valued lookup tables for `AND`, `OR`, and `NOT` (with `NAND`, `NOR`, `BUFF`, and `FROM` built from those). `XOR` and `XNOR` are evaluated with integer `!=` and `==`.

A report that contains `TIMEOUT` lines depends on how fast `clock()` advances on that host. `c17` and `c880` finish with every fault `SUCCESS` and reproduce the report files that used to be committed. A fresh `c1355` run on the machine that checked this Makefile finished, and the report differed from the previously committed `c1355.podem`. Rerunning the previously committed `project` binary on that same machine agreed with the new build.

## Circuits

`data/isc/` contains these netlists: `c17`, `c880`, `c1355`, `c1908`, `c2670`, `c3540`, `c5315`, and `c7552`.

## Build

History documents `make`, `./project`, and `make clean`, and it does not contain a Makefile. The Makefile at the root is that interface.

You need `make` and a C compiler that accepts `-std=gnu11`. The sources call `bzero` from POSIX `strings.h`. `make` uses `gcc` unless `CC` is already set.

```bash
make
```

`make` writes `./project`, puts object files in `build/`, and creates `data/out/` when that directory is missing. The current sources warn about unused variables and a nested comment. The link still produces `./project`.

```bash
make check   # build, run c17, and require a non-empty report
make clean   # remove ./project, build/, and generated reports
```

## Usage

Run these commands from the repository root. A file name with no `/` is read from `data/isc/` and written under `data/out/`. A path that already contains `/` is opened as given.

```bash
./project c17.isc c17.podem
./project data/isc/c880.isc /tmp/c880.podem
```

With fewer than three arguments the program prints:

```text
Usage: ./project <isc_file> <output_file>
```

and exits 1. A missing netlist prints `Unable to open isc file: ...` and exits 1.

## Example: c17

`make check` printed:

```text
Total: 23
Npi: 5 Npo: 2
Total no of gates: 23
Fault Coverage: 100.00%
Untestable: 0.00%
Timeout: 0.00%
```

For this file, `Npi: 5` and `Npo: 2` match the primary-input and primary-output counts in the `c17.isc` header. `Total: 23` is the highest node id. The header's "17 lines" figure is a different count, and the program does not print it.

`data/out/c17.podem` was:

```text
g1/0 SUCCESS
g1/1 SUCCESS
g2/0 SUCCESS
g2/1 SUCCESS
g3/0 SUCCESS
g3/1 SUCCESS
g6/0 SUCCESS
g6/1 SUCCESS
g7/0 SUCCESS
g7/1 SUCCESS
g8/0 SUCCESS
g8/1 SUCCESS
g9/0 SUCCESS
g9/1 SUCCESS
g10/0 SUCCESS
g10/1 SUCCESS
g11/0 SUCCESS
g11/1 SUCCESS
g14/0 SUCCESS
g14/1 SUCCESS
g15/0 SUCCESS
g15/1 SUCCESS
g16/0 SUCCESS
g16/1 SUCCESS
g19/0 SUCCESS
g19/1 SUCCESS
g20/0 SUCCESS
g20/1 SUCCESS
g21/0 SUCCESS
g21/1 SUCCESS
g22/0 SUCCESS
g22/1 SUCCESS
g23/0 SUCCESS
g23/1 SUCCESS


Fault Coverage: 100.00%
Untestable: 0.00%
Timeout: 0.00%
```

That file matches the `c17.podem` that used to be committed.

## Layout

```text
Makefile                 build, check, and clean
src/main.c               parse arguments, try every fault, print the summary
src/input.c              list helpers and the .isc parser
src/input.h              limits, the GATE struct, and prototypes
src/user.c               five-valued implication and the PODEM search
data/isc/                netlists listed above
data/out/                reports from ./project; only a .gitkeep is tracked
.github/workflows/build.yml
```

`./project` and `build/` are build products. `data/out/*.podem`, `*.pattern`, and `*.res` are generated reports. `.gitignore` keeps them out of the tree. `.gitattributes` marks the netlists as vendored and those report names as generated, so a future `*.res` file (a ReScript extension) cannot take over the language bar.

## Where the files came from

The sources arrived in the commit `add files from unix storage`, authored from an SIU Unix account (`siu.edu`). `ReadIsc` still contains the comment `INSERT CODE HERE`, and `src/input.h` labels the functions in `src/user.c` as user-defined. That is the shape of a course skeleton that has been filled in. The tree does not name a course, a semester, or another author. A later change moved the files under `src/` and `data/` and taught `main` to open those directories.

## License

This repository has no `LICENSE` file. The owner has to choose one before the code can be reused.
