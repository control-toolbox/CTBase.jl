# [Error Handling and CTBase Exceptions](@id guide-exceptions)

```@meta
CurrentModule = CTBase
```

CTBase defines a small hierarchy of domain-specific exceptions to make error
handling explicit and consistent across the control-toolbox ecosystem.

All custom exceptions inherit from [`CTBase.Exceptions.CTException`](@ref):

```julia
abstract type CTBase.Exceptions.CTException <: Exception end
```

## Exception Hierarchy

```text
CTBase.Exceptions.CTException (abstract)
├── IncorrectArgument      # Input validation errors
├── PreconditionError      # Order of operations, state validation
├── NotImplemented         # Unimplemented interface methods
├── ParsingError           # Parsing errors
├── AmbiguousDescription   # Ambiguous or incorrect descriptions
├── ExtensionError         # Missing optional dependencies
└── SolverFailure          # Solver/integrator failures
```

## General Error Handling Pattern

You should generally catch exceptions like this:

```julia
try
    # call into CTBase or a package built on top of it
catch e
    if e isa CTBase.Exceptions.CTException
        # handle CTBase domain errors in a uniform way
        @warn "CTBase error" exception=(e, catch_backtrace())
    else
        # non-CTBase error: rethrow so it is not hidden
        rethrow()
    end
end
```

This pattern avoids accidentally swallowing unrelated internal errors while still
giving you a single place to handle all CTBase-specific problems.

## Input Validation Exceptions

### [IncorrectArgument](@id incorrect-argument-tutorial)

```julia
CTBase.Exceptions.IncorrectArgument <: CTBase.Exceptions.CTException
```

**When to use**: Thrown when an individual argument is invalid or violates a constraint.

**Fields**:

- `msg::String`: Error message
- `got::Union{String,Nothing}`: The invalid value received (optional)
- `expected::Union{String,Nothing}`: What was expected (optional)
- `suggestion::Union{String,Nothing}`: How to fix the problem (optional)
- `context::Union{String,Nothing}`: Where the error occurred (optional)

**Examples**:

Adding a duplicate description:

```@repl
using CTBase: CTBase
algorithms = CTBase.Descriptions.add((), (:a, :b))
CTBase.Descriptions.add(algorithms, (:a, :b))  # Error: duplicate

```

Using invalid indices for the Unicode helpers:

```@repl
using CTBase: CTBase
CTBase.Unicode.ctindice(-1)  # Error: must be between 0 and 9
```

**Use this exception** whenever *one input value* is outside the allowed domain
(wrong range, duplicate, empty when it must not be, etc.).

### [AmbiguousDescription](@id ambiguous-description-tutorial)

```julia
CTBase.Exceptions.AmbiguousDescription <: CTBase.Exceptions.CTException
```

**When to use**: Thrown when a description (a tuple of `Symbol`s) cannot be matched to any known
valid description.

**Fields**:

- `msg::String`: Error message (keyword `msg`, default `"cannot find matching description"`)
- `description::Tuple{Vararg{Symbol}}`: The requested description (positional argument)
- `candidates::Union{Vector{String},Nothing}`: The catalog, displayed as `Available` (optional)
- `suggestion::Union{String,Nothing}`: How to fix the problem, e.g. the closest matches (optional)
- `context::Union{String,Nothing}`: Where the error occurred (optional)
- `diagnostic::Union{String,Nothing}`: Why matching failed, e.g. `"unknown symbols"` (optional)

**Example**:

```@repl
using CTBase: CTBase
D = ((:a, :b), (:a, :b, :c), (:b, :c))
CTBase.Descriptions.complete(:f; descriptions=D)  # Error: no match found

```

**Use this exception** when *the high-level choice of description itself* is wrong
or ambiguous and there is no sensible default.

## Precondition and State Exceptions

### [PreconditionError](@id precondition-error-tutorial)

```julia
CTBase.Exceptions.PreconditionError <: CTBase.Exceptions.CTException
```

**When to use**: Thrown when a function is called in the wrong order or when the system is in an invalid state.

**Fields**:

- `msg::String`: Error message
- `reason::Union{String,Nothing}`: Why the precondition failed (optional)
- `suggestion::Union{String,Nothing}`: How to fix the problem (optional)
- `context::Union{String,Nothing}`: Where the error occurred (optional)

**Examples**:

System initialization order:

```julia
function configure!(state::SystemState, config::Dict)
    if !state.initialized
        throw(CTBase.Exceptions.PreconditionError(
            "System must be initialized before configuration",
            reason="initialize! not called yet",
            suggestion="Call initialize!(state) before configure!",
            context="system configuration"
        ))
    end
    # ... configure system ...
end
```

State validation:

```julia
function dynamics!(ocp::PreModel, f::Function)
    if !__is_state_set(ocp)
        throw(CTBase.Exceptions.PreconditionError(
            "State must be set before defining dynamics",
            reason="state has not been defined yet",
            suggestion="Call state!(ocp, dimension) before dynamics!",
            context="dynamics! function"
        ))
    end
    # ... set dynamics ...
end
```

**Use this exception** for:

- Functions called in the wrong order
- Operations on uninitialized objects
- State machine violations
- Workflow step dependencies

**Distinction from `IncorrectArgument`**:

- [`CTBase.Exceptions.IncorrectArgument`](@ref): The *value* of an argument is wrong
- [`CTBase.Exceptions.PreconditionError`](@ref): The *timing* or *state* is wrong

## Implementation Exceptions

### [NotImplemented](@id not-implemented-tutorial)

```julia
CTBase.Exceptions.NotImplemented <: CTBase.Exceptions.CTException
```

**When to use**: Used to mark interface points that must be implemented by concrete subtypes.

**Fields**:

- `msg::String`: Error message
- `required_method::Union{String,Nothing}`: Method signature that needs implementation (optional)
- `suggestion::Union{String,Nothing}`: How to implement (optional)
- `context::Union{String,Nothing}`: Where the error occurred (optional)

**Example**:

The typical pattern is to provide a method on an abstract type that throws
`NotImplemented`, and then override it in each concrete implementation:

```julia
abstract type MyAbstractAlgorithm end

function run!(algo::MyAbstractAlgorithm, state)
    throw(CTBase.Exceptions.NotImplemented(
        "run! is not implemented for $(typeof(algo))",
        required_method="run!(::$(typeof(algo)), state)",
        suggestion="Implement run! for your algorithm type",
        context="algorithm execution"
    ))
end

# Concrete implementation
struct MyConcreteAlgorithm <: MyAbstractAlgorithm end

function run!(algo::MyConcreteAlgorithm, state)
    # actual implementation
end
```

**Use this exception** when defining *interfaces* and you want an explicit,
typed error rather than a generic `error("TODO")`.

## Parsing and Extension Exceptions

### [ParsingError](@id parsing-error-tutorial)

```julia
CTBase.Exceptions.ParsingError <: CTBase.Exceptions.CTException
```

**When to use**: Intended for errors detected during parsing of input structures or DSLs
(domain-specific languages).

**Fields**:

- `msg::String`: Error message
- `location::Union{String,Nothing}`: Where in the input the error occurred (optional)
- `suggestion::Union{String,Nothing}`: How to fix the syntax (optional)
- `context::Union{String,Nothing}`: Where the error occurred (optional)
- `issues::Vector{Issue}`: Every problem found, when there are several (empty by default)

**Example**:

```@repl
using CTBase: CTBase
throw(CTBase.Exceptions.ParsingError(
    "unexpected token 'end'",
    location="line 42, column 10",
    suggestion="Check for unmatched 'begin' or remove extra 'end'"
))

```

A parser that finds several problems reports them together, each as an
[`Issue`](@ref CTBase.Exceptions.Issue) with its own message, suggestion and context:

```@repl
using CTBase: CTBase
throw(CTBase.Exceptions.ParsingError(
    "2 statements are not understood";
    issues=[
        CTBase.Exceptions.Issue("unknown name y"; context="line 3"),
        CTBase.Exceptions.Issue("missing bound"; suggestion="add an upper bound"),
    ],
))
```

**Use this exception** when parsing user input, configuration files, or DSL expressions.

### [ExtensionError](@id extension-error-tutorial)

```julia
CTBase.Exceptions.ExtensionError <: CTBase.Exceptions.CTException
```

**When to use**: Thrown when a feature requires optional dependencies (weak dependencies) that are not loaded.

**Fields**:

- `msg::String`: Error message (keyword `message`)
- `weakdeps::Tuple{Vararg{Symbol}}`: Names of missing packages (positional arguments)
- `feature::Union{String,Nothing}`: What feature needs the dependencies (optional)
- `context::Union{String,Nothing}`: Where the error occurred (optional)

**Example**:

```julia
function plot_results(data)
    throw(CTBase.Exceptions.ExtensionError(
        :Plots,
        feature="result visualization",
        context="plot_results function"
    ))
end
```

The enriched display automatically suggests:

```@repl
using CTBase: CTBase
throw(CTBase.Exceptions.ExtensionError(
    :Plots,
    feature="result visualization",
    context="plot_results function",
))

```

**Use this exception** when:

- A feature requires optional packages
- Extensions are not loaded
- Weak dependencies are missing

## Solver and Integrator Exceptions

### [SolverFailure](@id solver-failure-tutorial)

```julia
CTBase.Exceptions.SolverFailure <: CTBase.Exceptions.CTException
```

**When to use**: Thrown when a solver (ODE integrator, optimization solver, linear solver, etc.)
fails to complete successfully or returns an error code.

**Fields**:

- `msg::String`: Error message describing the failure
- `retcode::Union{String,Nothing}`: Solver-specific return code (optional)
- `suggestion::Union{String,Nothing}`: How to fix the problem (optional)
- `context::Union{String,Nothing}`: Where the error occurred (optional)

**Example**:

```@example solver-failure
using CTBase: CTBase
function integrate_ode(system, integrator)
    result = solve(system, integrator)
    if result.retcode != :Success
        throw(CTBase.Exceptions.SolverFailure(
            "ODE integration failed",
            retcode=string(result.retcode),
            suggestion="Reduce time step or check initial conditions",
            context="SciML integrator"
        ))
    end
    return result
end
nothing # hide
```

The enriched display shows the solver-specific return code:

```@repl solver-failure
throw(CTBase.Exceptions.SolverFailure(
    "ODE integration failed",
    retcode=":Unstable",
    suggestion="Reduce time step or check initial conditions",
    context="SciML integrator",
))

```

**Common return codes**:

- **SciML integrators**: `:Unstable`, `:DtLessThanMin`, `:MaxIters`, `:Success`
- **NLP solvers**: `:Infeasible`, `:MaxIterations`, `:Stalled`, `:FirstOrder`
- **Linear solvers**: Condition number indicators, singular matrix flags

**Use this exception** when:

- ODE integration fails in CTFlows
- Optimization solver does not converge in CTDirect
- Linear system is ill-conditioned
- Any numerical solver returns a failure status

**Distinction from other exceptions**:

- [`CTBase.Exceptions.IncorrectArgument`](@ref): The *input* is invalid
- [`CTBase.Exceptions.PreconditionError`](@ref): The *state* or *timing* is wrong
- [`CTBase.Exceptions.SolverFailure`](@ref): The *numerical computation* itself failed

## Quick Reference: Which Exception to Use?

Constructors below are written relative to `CTBase.Exceptions` (e.g. `using CTBase: Exceptions`, then `throw(Exceptions.IncorrectArgument(...))`).

| Situation | Exception | Example |
|:----------|:----------|:--------|
| Invalid argument value | [`CTBase.Exceptions.IncorrectArgument`](@ref) | `IncorrectArgument("x must be > 0"; got="-5")` |
| Wrong function call order | [`CTBase.Exceptions.PreconditionError`](@ref) | `PreconditionError("Must init first")` |
| Unimplemented interface | [`CTBase.Exceptions.NotImplemented`](@ref) | `NotImplemented("run! not implemented")` |
| Parsing error | [`CTBase.Exceptions.ParsingError`](@ref) | `ParsingError("unexpected token")` |
| Ambiguous description | [`CTBase.Exceptions.AmbiguousDescription`](@ref) | `AmbiguousDescription((:x,))` |
| Missing optional dependency | [`CTBase.Exceptions.ExtensionError`](@ref) | `ExtensionError(:Plots)` |
| Solver/integrator failure | [`CTBase.Exceptions.SolverFailure`](@ref) | `SolverFailure("ODE failed")` |

## Enriched Error Display

All CTBase exceptions provide an enriched, user-friendly display with:

- **Type name** on line 1, with caller location when available
- **Pipe-box layout** using `│` separators for visual structure
- **Aligned labels** (Got, Expected, Reason, Hint, Context, …) padded to a common width
- **Color coding**: red for type name, yellow for warnings, green for hints
- **Dynamic Hint** for `ExtensionError` generated from `weakdeps`

Example of enriched display:

```text
PreconditionError → configure!,  MyModule.jl:42
│
│  System must be initialized before configuration
│
│  Reason  initialize! not called yet
│
│  Context  system configuration
│  Hint     Call initialize!(state) before configure!
└─
```

This makes debugging faster by providing all the information needed to understand and fix the problem.

### In a compiled program

The display can be compiled with `juliac --trim=safe` on Julia 1.13. A compiled program must catch the exception, and find its type by `isa` before it calls `showerror`, since a call on a value of unknown type cannot be compiled:

```julia
function report(@nospecialize(e))
    if e isa CTBase.Exceptions.IncorrectArgument
        showerror(Core.stdout, e)
    elseif e isa CTBase.Exceptions.PreconditionError
        showerror(Core.stdout, e)
    end
    return nothing
end
```

The text is the same as under `julia`, without the location on line 1.

An [`Issue`](@ref CTBase.Exceptions.Issue) can be printed too. So can the error thrown when a trait is asked of an object that does not have it (see [Traits](@ref guide-traits)): its message then names the accessor of the trait, `time_dependence` for example, and not the function that was called, whose name a compiled program does not have.

## Best Practices

- **Choose the right exception type**: Use the decision table above
- **Provide context**: Always fill in optional fields when available
- **Be specific**: Include actual values in error messages
- **Suggest solutions**: Help users fix the problem
- **Catch specifically**: Use `e isa SpecificException` rather than catching all exceptions
- **Don't hide errors**: Only catch exceptions you can handle

## See Also

- [Descriptions Tutorial](@ref guide-descriptions): Understanding the description system
- [Test Runner Guide](@ref guide-test-runner): Testing exception handling
