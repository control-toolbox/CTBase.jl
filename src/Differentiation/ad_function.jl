"""
$(TYPEDEF)

The function that `CTBase.Differentiation` gives to an AD backend: a callable wrapper of
the closure built from the active argument, `f(x) = g.f(x)`.

Its type names the functions differentiated by CTBase, so that the extension
`CTBaseForwardDiff` can order the ForwardDiff tags of these functions by their nesting
rather than by ForwardDiff's counter. The counter is wrong when an outer tag was counted
while another package was precompiling (control-toolbox/CTBase.jl#680,
JuliaDiff/ForwardDiff.jl#714).

# Fields
- `f::F`: the wrapped function of one argument.

# Example
```julia-repl
julia> using CTBase: Differentiation

julia> g = Differentiation.ADFunction(x -> 2x);

julia> g(3)
6
```
"""
struct ADFunction{F} <: Function
    f::F
end

"""
$(TYPEDSIGNATURES)

Evaluate the wrapped function at `x`.
"""
(g::ADFunction)(x) = g.f(x)
