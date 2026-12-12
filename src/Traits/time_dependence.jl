# =============================================================================
# Time-dependence trait types
#
# These were historically defined in CTModels.Components; they now live here so
# the whole ecosystem (CTModels, CTFlows, ...) shares a single set of types.
# Concrete, like the tags of the other families: used as a type parameter (`Model{TD,...}`
# in CTModels), or as a value, `Autonomous()`.
# =============================================================================

"""
$(TYPEDEF)

Abstract base type representing time dependence of an object (e.g. an optimal
control problem, a vector field, a Hamiltonian).

Used as a type parameter to distinguish between autonomous and non-autonomous
objects at the type level, enabling dispatch and compile-time optimisations.

See also: [`CTBase.Traits.Autonomous`](@extref), [`CTBase.Traits.NonAutonomous`](@extref).
"""
abstract type TimeDependence <: AbstractTrait end

"""
$(TYPEDEF)

Type tag indicating that the dynamics and other functions do not explicitly
depend on time. For autonomous systems, the dynamics have the form `ẋ = f(x, u)`
rather than `ẋ = f(t, x, u)`.

See also: [`CTBase.Traits.TimeDependence`](@extref), [`CTBase.Traits.NonAutonomous`](@extref).
"""
struct Autonomous <: TimeDependence end

"""
$(TYPEDEF)

Type tag indicating that the dynamics and other functions explicitly depend on
time. For non-autonomous systems, the dynamics have the form `ẋ = f(t, x, u)`.

See also: [`CTBase.Traits.TimeDependence`](@extref), [`CTBase.Traits.Autonomous`](@extref).
"""
struct NonAutonomous <: TimeDependence end

# =============================================================================
# Time-dependence trait contract
# =============================================================================

"""
$(TYPEDSIGNATURES)

Check if the object has the time-dependence trait.

This fallback method throws an error indicating the object does not support
time-dependence queries. Concrete types that have the trait should implement
`has_time_dependence_trait(obj::MyType) = true`.

The calling function name is automatically detected from the stacktrace
for better error messages.

# Arguments
- `obj::Any`: The object to check.

# Throws
- [`CTBase.Exceptions.IncorrectArgument`](@extref): Always, indicating the object does not have the trait.

See also: [`CTBase.Traits.TimeDependence`](@extref), [`CTBase.Traits.time_dependence`](@extref).
"""
function has_time_dependence_trait(obj::Any)
    return _throw_missing_trait(
        obj, :has_time_dependence_trait, :time_dependence, "time-dependence"
    )
end

"""
$(TYPEDSIGNATURES)

Return the time-dependence trait value for the object.

This fallback method throws an error indicating the method is not implemented.
Concrete types that have the trait should implement `time_dependence(obj::MyType)`
to return the specific trait value (`Autonomous` or `NonAutonomous`).

# Arguments
- `obj::Any`: The object to query.

# Throws
- [`CTBase.Exceptions.NotImplemented`](@extref): Always, indicating the method must be implemented.

See also: [`CTBase.Traits.TimeDependence`](@extref), [`CTBase.Traits.has_time_dependence_trait`](@extref).
"""
function time_dependence(obj::Any)
    has_time_dependence_trait(obj)
    return _throw_trait_not_implemented(
        obj, :time_dependence, "time-dependence", "Autonomous or NonAutonomous"
    )
end

"""
$(TYPEDSIGNATURES)

A time-dependence value, such as `Autonomous()`, has the time-dependence trait.

See also: [`CTBase.Traits.time_dependence`](@extref).
"""
has_time_dependence_trait(::TimeDependence) = true

"""
$(TYPEDSIGNATURES)

Return the type of a time-dependence value: the predicates of the family thus apply to the values
themselves, as in `is_autonomous(Autonomous())`.

See also: [`CTBase.Traits.TimeDependence`](@extref).
"""
time_dependence(trait::TimeDependence) = typeof(trait)

"""
$(TYPEDSIGNATURES)

Return true if the object is autonomous (time-independent).

Checks that the object has the time-dependence trait, then returns true
if `time_dependence(obj)` is `Autonomous`.

# Arguments
- `obj::Any`: The object to check.

# Returns
- `Bool`: true if the object is autonomous.

# Throws
- [`CTBase.Exceptions.IncorrectArgument`](@extref): If the object does not support time-dependence queries.
- [`CTBase.Exceptions.NotImplemented`](@extref): If `time_dependence` is not implemented for the object type.

See also: [`CTBase.Traits.TimeDependence`](@extref), [`CTBase.Traits.time_dependence`](@extref).
"""
function is_autonomous(obj::Any)
    has_time_dependence_trait(obj)
    return time_dependence(obj) === Autonomous
end

"""
$(TYPEDSIGNATURES)

Return true if the object is non-autonomous (time-dependent).

Checks that the object has the time-dependence trait, then returns true
if `time_dependence(obj)` is `NonAutonomous`.

# Arguments
- `obj::Any`: The object to check.

# Returns
- `Bool`: true if the object is non-autonomous.

# Throws
- [`CTBase.Exceptions.IncorrectArgument`](@extref): If the object does not support time-dependence queries.
- [`CTBase.Exceptions.NotImplemented`](@extref): If `time_dependence` is not implemented for the object type.

See also: [`CTBase.Traits.TimeDependence`](@extref), [`CTBase.Traits.time_dependence`](@extref).
"""
function is_nonautonomous(obj::Any)
    has_time_dependence_trait(obj)
    return time_dependence(obj) === NonAutonomous
end

# =============================================================================
# Time-dependence join
# =============================================================================

"""
$(TYPEDSIGNATURES)

Join of time dependences: `Autonomous` only if all of them are `Autonomous`,
`NonAutonomous` otherwise. With a single argument, return it.

The arguments are trait values (types), as returned by
[`CTBase.Traits.time_dependence`](@extref). A composed object, such as a Hamiltonian built
from a pseudo-Hamiltonian and a control law, depends on time as soon as one of its parts
does. The result is a compile-time constant when the arguments are.

# Arguments
- `TD`: a time dependence, `Autonomous` or `NonAutonomous`. With several arguments, see the
  two-argument and the n-argument methods.

# Returns
- `Type{<:TimeDependence}`: `TD` itself.

# Example

```julia-repl
julia> using CTBase: Traits

julia> Traits.join_time_dependence(Traits.Autonomous)
CTBase.Traits.Autonomous

julia> Traits.join_time_dependence(Traits.Autonomous, Traits.NonAutonomous)
CTBase.Traits.NonAutonomous

julia> Traits.join_time_dependence(Traits.Autonomous, Traits.Autonomous, Traits.Autonomous)
CTBase.Traits.Autonomous
```

See also: [`CTBase.Traits.join_variable_dependence`](@extref),
[`CTBase.Traits.time_dependence`](@extref), [`CTBase.Traits.TimeDependence`](@extref).
"""
join_time_dependence(::Type{TD}) where {TD<:TimeDependence} = TD

"""
$(TYPEDSIGNATURES)

Join of two `Autonomous` time dependences: `Autonomous`.

See also: [`CTBase.Traits.join_time_dependence`](@extref).
"""
join_time_dependence(::Type{Autonomous}, ::Type{Autonomous}) = Autonomous

"""
$(TYPEDSIGNATURES)

Join of two time dependences, at least one of them `NonAutonomous`: `NonAutonomous`.

See also: [`CTBase.Traits.join_time_dependence`](@extref).
"""
function join_time_dependence(::Type{<:TimeDependence}, ::Type{<:TimeDependence})
    return NonAutonomous
end

"""
$(TYPEDSIGNATURES)

Join of three or more time dependences, folded from the left: `Autonomous` only if all of
them are.

See also: [`CTBase.Traits.join_time_dependence`](@extref).
"""
function join_time_dependence(
    ::Type{TD1}, ::Type{TD2}, ::Type{TD3}, rest::Type{<:TimeDependence}...
) where {TD1<:TimeDependence,TD2<:TimeDependence,TD3<:TimeDependence}
    return join_time_dependence(join_time_dependence(TD1, TD2), TD3, rest...)
end
