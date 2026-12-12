"""
$(TYPEDEF)

Abstract supertype for variable-dependence traits.

# Trait Pattern

Objects that have a variable-dependence trait must implement two methods:
- `has_variable_dependence_trait(obj::MyType) = true`: Indicates the type has this trait
- `variable_dependence(obj::MyType)`: Returns the specific trait value (`Fixed` or `NonFixed`)

Once these are implemented, the object automatically gains:
- `is_variable(obj)`: Returns true if `variable_dependence(obj)` is `NonFixed`
- `is_nonvariable(obj)`: Returns true if `variable_dependence(obj)` is `Fixed`
- `has_variable(obj)`: Alias for `is_variable` (CTModels compatibility)

If `has_variable_dependence_trait` is not implemented or returns `false`,
calling `is_variable`, `is_nonvariable`, `has_variable`, or `variable_dependence` will throw an error
indicating the object does not support variable-dependence queries.
"""
abstract type VariableDependence <: AbstractTrait end

"""
$(TYPEDEF)

Trait indicating the system or function has no variable parameters.

Indicates that the system operates with fixed parameters only, without additional
variable arguments that can be treated as dynamic variables during integration.

Common use cases include:
- Functions with fixed parameters only
- Systems with constant parameters that are not integrated
- Configurations where all parameters are known at compile time

See also: [`CTBase.Traits.NonFixed`](@extref), [`CTBase.Traits.VariableDependence`](@extref).
"""
struct Fixed <: VariableDependence end

"""
$(TYPEDEF)

Trait indicating the system or function depends on variable parameters.

Indicates that the system operates with additional variable parameters that can
be treated as dynamic variables during integration or optimization. These variables
may be integrated alongside state variables or used for sensitivity analysis.

Common use cases include:
- Functions with an extra variable argument `v`
- Systems with parameters that vary during integration
- Configurations where parameters are treated as control variables
- Sensitivity analysis and parameter estimation

See also: [`CTBase.Traits.Fixed`](@extref), [`CTBase.Traits.VariableDependence`](@extref).
"""
struct NonFixed <: VariableDependence end

"""
Alias of [`CTBase.Traits.Fixed`](@extref), in the words of an optimal control problem: the
problem has no optimisation variable.

See also: [`CTBase.Traits.WithVariable`](@extref), [`CTBase.Traits.has_variable`](@extref).
"""
const NoVariable = Fixed

"""
Alias of [`CTBase.Traits.NonFixed`](@extref), in the words of an optimal control problem:
the problem has an optimisation variable.

See also: [`CTBase.Traits.NoVariable`](@extref), [`CTBase.Traits.has_variable`](@extref).
"""
const WithVariable = NonFixed

# =============================================================================
# Check has trait
# =============================================================================

"""
$(TYPEDSIGNATURES)

Check if the object has the variable-dependence trait.

This fallback method throws an error indicating the object does not support
variable-dependence queries. Concrete types that have the trait should implement
`has_variable_dependence_trait(obj::MyType) = true`.

The calling function name is automatically detected from the stacktrace
for better error messages.

# Arguments
- `obj::Any`: The object to check.

# Throws
- [`CTBase.Exceptions.IncorrectArgument`](@extref): Always, indicating the object does not have the trait.

See also: [`CTBase.Traits.VariableDependence`](@extref), [`CTBase.Traits.variable_dependence`](@extref).
"""
function has_variable_dependence_trait(obj::Any)
    return _throw_missing_trait(
        obj, :has_variable_dependence_trait, :variable_dependence, "variable-dependence"
    )
end

"""
$(TYPEDSIGNATURES)

Return the variable-dependence trait value for the object.

This fallback method throws an error indicating the method is not implemented.
Concrete types that have the trait should implement `variable_dependence(obj::MyType)`
to return the specific trait value (`Fixed` or `NonFixed`).

# Arguments
- `obj::Any`: The object to query.

# Throws
- [`CTBase.Exceptions.NotImplemented`](@extref): Always, indicating the method must be implemented.

See also: [`CTBase.Traits.VariableDependence`](@extref), [`CTBase.Traits.has_variable_dependence_trait`](@extref).
"""
function variable_dependence(obj::Any)
    has_variable_dependence_trait(obj)
    return _throw_trait_not_implemented(
        obj, :variable_dependence, "variable-dependence", "Fixed or NonFixed"
    )
end

"""
$(TYPEDSIGNATURES)

A variable-dependence value, such as `Fixed()`, has the variable-dependence trait.

See also: [`CTBase.Traits.variable_dependence`](@extref).
"""
has_variable_dependence_trait(::VariableDependence) = true

"""
$(TYPEDSIGNATURES)

Return the type of a variable-dependence value: the predicates of the family thus apply to the values
themselves, as in `has_variable(NonFixed())`.

See also: [`CTBase.Traits.VariableDependence`](@extref).
"""
variable_dependence(trait::VariableDependence) = typeof(trait)

# =============================================================================
# Trait accessors
# =============================================================================

"""
$(TYPEDSIGNATURES)

Return true if the object depends on variable parameters.

Checks that the object has the variable-dependence trait, then returns true
if `variable_dependence(obj)` is `NonFixed`.

# Arguments
- `obj::Any`: The object to check.

# Returns
- `Bool`: true if the object depends on variable parameters.

# Throws
- [`CTBase.Exceptions.IncorrectArgument`](@extref): If the object does not support variable-dependence queries.
- [`CTBase.Exceptions.NotImplemented`](@extref): If `variable_dependence` is not implemented for the object type.

See also: [`CTBase.Traits.VariableDependence`](@extref), [`CTBase.Traits.variable_dependence`](@extref).
"""
function is_variable(obj::Any)
    has_variable_dependence_trait(obj)
    return variable_dependence(obj) === NonFixed
end

"""
$(TYPEDSIGNATURES)

Return true if the object does not depend on variable parameters.

Checks that the object has the variable-dependence trait, then returns true
if `variable_dependence(obj)` is `Fixed`.

# Arguments
- `obj::Any`: The object to check.

# Returns
- `Bool`: true if the object does not depend on variable parameters.

# Throws
- [`CTBase.Exceptions.IncorrectArgument`](@extref): If the object does not support variable-dependence queries.
- [`CTBase.Exceptions.NotImplemented`](@extref): If `variable_dependence` is not implemented for the object type.

See also: [`CTBase.Traits.VariableDependence`](@extref), [`CTBase.Traits.variable_dependence`](@extref).
"""
function is_nonvariable(obj::Any)
    has_variable_dependence_trait(obj)
    return variable_dependence(obj) === Fixed
end

"""
$(TYPEDSIGNATURES)

Return true if the object depends on variable parameters.

Checks that the object has the variable-dependence trait, then returns true
if `variable_dependence(obj)` is `NonFixed`.

# Arguments
- `obj::Any`: The object to check.

# Returns
- `Bool`: true if the object depends on variable parameters.

# Throws
- [`CTBase.Exceptions.IncorrectArgument`](@extref): If the object does not support variable-dependence queries.
- [`CTBase.Exceptions.NotImplemented`](@extref): If `variable_dependence` is not implemented for the object type.

See also: [`CTBase.Traits.is_variable`](@extref), [`CTBase.Traits.VariableDependence`](@extref).
"""
has_variable(obj::Any) = is_variable(obj)

# =============================================================================
# Variable-dependence join
# =============================================================================

"""
$(TYPEDSIGNATURES)

Join of variable dependences: `Fixed` only if all of them are `Fixed`, `NonFixed`
otherwise. With a single argument, return it.

The arguments are trait values (types), as returned by
[`CTBase.Traits.variable_dependence`](@extref). A composed object, such as a Hamiltonian
built from a pseudo-Hamiltonian and a control law, depends on the variable as soon as one
of its parts does. The result is a compile-time constant when the arguments are.

# Arguments
- `VD`: a variable dependence, `Fixed` or `NonFixed`. With several arguments, see the
  two-argument and the n-argument methods.

# Returns
- `Type{<:VariableDependence}`: `VD` itself.

# Example

```julia-repl
julia> using CTBase: Traits

julia> Traits.join_variable_dependence(Traits.Fixed)
CTBase.Traits.Fixed

julia> Traits.join_variable_dependence(Traits.Fixed, Traits.NonFixed)
CTBase.Traits.NonFixed

julia> Traits.join_variable_dependence(Traits.Fixed, Traits.Fixed, Traits.Fixed)
CTBase.Traits.Fixed
```

See also: [`CTBase.Traits.join_time_dependence`](@extref),
[`CTBase.Traits.variable_dependence`](@extref), [`CTBase.Traits.VariableDependence`](@extref).
"""
join_variable_dependence(::Type{VD}) where {VD<:VariableDependence} = VD

"""
$(TYPEDSIGNATURES)

Join of two `Fixed` variable dependences: `Fixed`.

See also: [`CTBase.Traits.join_variable_dependence`](@extref).
"""
join_variable_dependence(::Type{Fixed}, ::Type{Fixed}) = Fixed

"""
$(TYPEDSIGNATURES)

Join of two variable dependences, at least one of them `NonFixed`: `NonFixed`.

See also: [`CTBase.Traits.join_variable_dependence`](@extref).
"""
function join_variable_dependence(
    ::Type{<:VariableDependence}, ::Type{<:VariableDependence}
)
    return NonFixed
end

"""
$(TYPEDSIGNATURES)

Join of three or more variable dependences, folded from the left: `Fixed` only if all of
them are.

See also: [`CTBase.Traits.join_variable_dependence`](@extref).
"""
function join_variable_dependence(
    ::Type{VD1}, ::Type{VD2}, ::Type{VD3}, rest::Type{<:VariableDependence}...
) where {VD1<:VariableDependence,VD2<:VariableDependence,VD3<:VariableDependence}
    return join_variable_dependence(join_variable_dependence(VD1, VD2), VD3, rest...)
end
