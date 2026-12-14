# test/

Test suite for CTBase.jl. Tests live under `suite/` and are organised by
**functionality**, not by `src/` layout. Each test file follows the pattern
`test_<name>.jl`: a module wrapper, a `test_<name>()` entry function, and a
redefinition of that function in the outer scope so the runner can discover it.

Testing conventions and execution rules:
[ct-conventions](https://github.com/control-toolbox/ct-conventions) (rules `TST1`–`TST7`, `method.md`).

## `trim/`: compilation with `juliac`

`trim/consumer.jl` is a program that uses what CTBase keeps compilable with
`juliac --trim=safe`. `trim/check.jl` compiles it, fails if a call is refused, and compares
its output with the one of `julia`. It is not part of the test suite: the workflow `Trim`
runs it on the pull requests that change the sources, outside releases, and it is not
required for a merge. By hand, with the current release of Julia:

```bash
julia --startup-file=no test/trim/check.jl
```

A new path that must stay compilable is added to `consumer.jl`. When a new release of Julia
makes the job fail, see the bound on the version in `src/Exceptions/location.jl`.
